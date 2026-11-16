'''
Part 2 - HexConfig.py
creates the watershed masterhex dataset and populates hexes with elevation if it exists

workflow:
1. mergehex
   - read all hex point files for the watershed
   - assign a unique global id to every hex cell
   - build the masterhex structure and maplist_full file

2. maketrimgrid
   - determine the full mapsheet extent from maplist_full
   - merge 100k trim rasters into a single 25 m trim grid
   - create a fallback elevation surface for later null filling

3. setn1n6
   - calculate the six neighbouring hex ids (n1-n6) for every cell
   - build the watershed hex topology used for network tracing 

4. makedemgrid
   - merge surrounding dem tiles for each mapsheet
   - calculate average elevation values around each hex centre
   - identify dem edge cells and dem null cells
   - create edge and null csv outputs for later infilling

5. export masterhex
   - write the completed masterhex dataset to the legacy binary format
   - preserve compatibility with subsequent sfm processing steps

python version notes:
- replaces vb random-access files with pandas
- replaces the centers.bin neighbour raster with coordinate lookups
- replaces manual tiff construction with rasterio processing
'''

from doctest import master
from pathlib import Path
import pandas as pd
import math
import rasterio
from rasterio.transform import rowcol
from rasterio.merge import merge
from rasterio.windows import from_bounds
from rasterio.transform import from_origin
import numpy as np
import struct
import sys
from datetime import datetime

pd.set_option("display.float_format", "{:.4f}".format) # no e :o
NO_NEIGHBOUR = 99999999

def log(message):
    """write message to logfile in mike style"""
    timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    with open(LOG_FILE, "a", newline="") as f:
        f.write(f"{timestamp},{message}\n")


def merge_hexes(hex_files):
    """Merge all HEX CSVs into one master dataframe, goes 1 mapsheet at a time"""
    dfs = []
    next_global_id = 1
    for file in hex_files:
        df = pd.read_csv(file, usecols=["NodeID", "Map", "HExid", "X0", "Y0",], skipinitialspace=True,
            dtype={ "NodeID": np.int32,  "Map": str, "HExid": str, "X0": np.float64, "Y0": np.float64,})

        n = len(df)
        df = df.rename(columns={"NodeID": "local_id","Map": "map","HExid": "hex_id16","X0": "cx","Y0": "cy",})
        df["map"] = (df["map"] .str.replace("HEX_", "MAP_", regex=False))
        df.insert(0, "global_id", np.arange(next_global_id, next_global_id + n, dtype=np.int32))
        next_global_id += n
        dfs.append(df)

    master = pd.concat(dfs,  ignore_index=True)
    n = len(master)
    master["sx"] = np.zeros(n, dtype=np.float32)
    master["sy"] = np.zeros(n, dtype=np.float32)
    master["inside"] = np.zeros(n, dtype=np.int8)
    master["dem"] = np.zeros(n, dtype=np.int8)
    master["ave100"] = np.zeros(n, dtype=np.float32)
    master["DOM"] = np.zeros(n, dtype=np.int8)
    master["RC"] = np.zeros(n, dtype=np.int8)
    master["Strahler"] = np.zeros(n, dtype=np.int8)
    master["Acc"] = np.zeros(n, dtype=np.int32)
    master["edge"] = np.zeros(n, dtype=np.int8)
    master["done"] = np.zeros(n, dtype=np.int8)
    master["status"] = np.zeros(n, dtype=np.int8)

    return master


def get_hex_offsets():
    """SetN1N6 hexagon geometry same as VB"""
    rx3 = math.sqrt(3)
    radius_o = ((400 * 2) / (3 * rx3)) ** 0.5
    radius_i = radius_o * rx3 / 2
    yheight = radius_o / 2
    yheight2 = radius_o + yheight
    xwidth2 = radius_o * rx3

    return radius_i, yheight2, xwidth2

'''
def make_trim_grid(base_folder, root_folder, watershed):
    """creates trim grid that covers maplist extent and clips to it, may be used when infilling in step 3"""
    maplist_file = (base_folder /f"_{watershed}_MapList_FULL.csv")
    maplist = pd.read_csv(maplist_file)
    max_x = (maplist["x"].max() + 10000)
    min_x = (maplist["x"].min())
    max_y = (maplist["y"].max())
    min_y = (maplist["y"].min() - 10000)
    hull_width = (max_x - min_x)
    hull_height = (max_y - min_y)
    cell = 25
    ncols = int(hull_width / cell)
    nrows = int(hull_height / cell)
    transform = from_origin(min_x, max_y, cell, cell)

    trim_array = np.full(( nrows, ncols), -9999, dtype=np.float32)
    trim_folder = ( root_folder / "_TRM")
    trim_files = sorted( trim_folder.glob( "TRM_*.tif"))

    for trim_file in trim_files:
        with rasterio.open(trim_file) as src:
            data = src.read(1)
            src_left = src.bounds.left
            src_right = src.bounds.right
            src_bottom = src.bounds.bottom
            src_top = src.bounds.top

            overlap_left = max(min_x, src_left)
            overlap_right = min(max_x, src_right)
            overlap_bottom = max(min_y, src_bottom)
            overlap_top = min(max_y, src_top)
            if (overlap_left >= overlap_right or overlap_bottom >= overlap_top):
                continue

            src_window = from_bounds(overlap_left, overlap_bottom, overlap_right, overlap_top, src.transform)
            dest_window = from_bounds(overlap_left, overlap_bottom, overlap_right, overlap_top, transform)
            src_data = src.read(1, window=src_window, boundless=True)
            r0 = int(dest_window.row_off)
            c0 = int(dest_window.col_off)
            r1 = (r0 + src_data.shape[0])
            c1 = (c0 + src_data.shape[1])
            trim_array[r0:r1, c0:c1] = src_data

    outfile = (trim_folder / f"{watershed}_TRIM.tif")
    with rasterio.open(outfile, "w", driver="GTiff", height=nrows, width=ncols, count=1, dtype=np.float32, crs="EPSG:3005", transform=transform, nodata=-9999) as dst:
        dst.write(trim_array, 1)
'''
def make_trim_grid(base_folder, root_folder, watershed):
    """Creates 25m TRIM grid with exact 1000-byte binary GeoTIFF header matching legacy VB6 output."""
    maplist_file = base_folder / f"_{watershed}_MapList_FULL.csv"
    maplist = pd.read_csv(maplist_file)

    max_x = float(maplist["x"].max() + 10000)
    min_x = float(maplist["x"].min())
    max_y = float(maplist["y"].max())
    min_y = float(maplist["y"].min() - 10000)

    hull_width = max_x - min_x
    hull_height = max_y - min_y
    cell = 25
    ncols = int(round(hull_width / cell))
    nrows = int(round(hull_height / cell))

    x_ul = min_x
    y_ul = max_y
    strip_bytecounts = ncols * nrows * 4

    # 1. Build exact 1000-byte GeoTIFF header matching VB6 Put #100
    header = bytearray(1000)

    # Little-endian TIFF header ("II", 42, IFD offset = 8) & 16 IFD entries
    header[0:8] = b"II" + struct.pack("<HI", 42, 8)
    header[8:10] = struct.pack("<H", 16)

    # 16 IFD entries x 12 bytes (<hHII preserves VB6 signed negative tagIDs)
    ifd_entries = [
        (256, 3, 1, ncols),             # ImageWidth
        (257, 3, 1, nrows),             # ImageLength
        (258, 3, 1, 32),                # BitsPerSample
        (259, 3, 1, 1),                 # Compression (Uncompressed)
        (262, 3, 1, 1),                 # PhotometricInterpretation
        (273, 4, 1, 1000),              # StripOffsets -> exact byte 1000
        (277, 3, 1, 1),                 # SamplesPerPixel
        (278, 3, 1, ncols),             # RowsPerStrip (matches VB quirk)
        (279, 4, 1, strip_bytecounts),  # StripByteCounts
        (284, 3, 1, 1),                 # PlanarConfiguration
        (339, 3, 1, 3),                 # SampleFormat (IEEE Float)
        (-31986, 12, 3, 200),           # ModelPixelScaleTag -> offset 200
        (-31614, 12, 6, 230),           # ModelTiepointTag -> offset 230
        (-30801, 3, 32, 280),           # GeoKeyDirectoryTag -> offset 280
        (-30799, 2, 25, 360),           # GeoAsciiParamsTag -> offset 360
        (-23423, 2, 5, 500),            # GDAL_NODATA -> offset 500
    ]

    offset = 10
    for tag_id, tag_type, tag_count, tag_val in ifd_entries:
        struct.pack_into("<hHII", header, offset, tag_id, tag_type, tag_count, tag_val)
        offset += 12

    # TIFFres (cellx, celly, cellz) at byte 200 (VB 201)
    struct.pack_into("<3d", header, 200, float(cell), float(cell), 0.0)

    # TIFFutms (tiepoint raster & model coords) at byte 230 (VB 231)
    struct.pack_into("<6d", header, 230, 0.0, 0.0, 0.0, x_ul, y_ul, 0.0)

    # GeoKeyDirectoryTag (NAD83 / BC Albers EPSG:3005) at byte 280 (VB 281)
    geo_keys = bytes([
        1, 0, 1, 0, 0, 0, 7, 0,
        0, 4, 0, 0, 1, 0, 1, 0,
        1, 4, 0, 0, 1, 0, 1, 0,
        2, 4, 177, 135, 18, 0, 0, 0,
        1, 8, 177, 135, 6, 0, 18, 0,
        6, 8, 0, 0, 1, 0, 142, 35,
        0, 12, 0, 0, 1, 0, 189, 11,
        4, 12, 0, 0, 1, 0, 41, 35,
    ])
    header[280 : 280 + len(geo_keys)] = geo_keys

    # GeoAsciiParamsTag at byte 360 (VB 361)
    geo_ascii = b"NAD83 / BC Albers|NAD83|\x00\x00\x00\x00\x00\x00\x00\x00"
    header[360 : 360 + len(geo_ascii)] = geo_ascii

    # GDAL_NODATA ("\x00-9999") at byte 499 (VB 500)
    nodata_bytes = bytes([0, 45, 57, 57, 57, 57])
    header[499 : 499 + len(nodata_bytes)] = nodata_bytes

    # 2. Sample 4000x4000 100k TRM tiles starting at byte 1000
    trim_folder = root_folder / "_TRM"
    trim_array = np.full((nrows, ncols), 0.0, dtype="<f4")

    j_coords = y_ul - np.arange(nrows, dtype=np.float64) * cell
    i_coords = x_ul + np.arange(ncols, dtype=np.float64) * cell

    tile_x_idx = np.floor(i_coords / 100000.0).astype(int)
    tile_y_idx = np.floor(j_coords / 100000.0).astype(int) + 1

    tile_cache = {}
    for ty in np.unique(tile_y_idx):
        row_mask = np.where(tile_y_idx == ty)[0]
        cy = ty * 100000.0
        ypos = np.floor((cy - j_coords[row_mask]) / cell).astype(int)

        for tx in np.unique(tile_x_idx):
            col_mask = np.where(tile_x_idx == tx)[0]
            cx = tx * 100000.0
            xdist = np.floor((i_coords[col_mask] - cx) / cell).astype(int)

            map100k = f"{tx * 10:03d}_{ty * 10:03d}"
            if map100k not in tile_cache:
                tile_file = trim_folder / f"TRM_{map100k}.tif"
                if tile_file.exists():
                    with open(tile_file, "rb") as tf:
                        tf.seek(1000)
                        tile_cache[map100k] = np.frombuffer(
                            tf.read(4000 * 4000 * 4), dtype="<f4"
                        ).reshape((4000, 4000))
                else:
                    tile_cache[map100k] = None

            tile_data = tile_cache[map100k]
            if tile_data is not None:
                trim_array[np.ix_(row_mask, col_mask)] = tile_data[np.ix_(ypos, xdist)]

    # 3. Write 1000-byte header + raw Float32 pixels
    outfile = trim_folder / f"{watershed}_TRIM.tif"
    with open(outfile, "wb") as f:
        f.write(header)
        f.write(trim_array.tobytes())

def set_n1_n6(master_df):
    """Set n1-n6 neighbour global_ids for each hexagon using hex geometry"""
    radius_i, yheight2, xwidth2 = get_hex_offsets()
    offsets = {
        "n1": (radius_i, yheight2),
        "n2": (xwidth2, 0),
        "n3": (radius_i, -yheight2),
        "n4": (-radius_i, -yheight2),
        "n5": (-xwidth2, 0),
        "n6": (-radius_i, yheight2),
    }
    # build coordinate lookup
    coord_lookup = {}
    for gid, cx, cy in zip(master_df["global_id"], master_df["cx"], master_df["cy"]):
        key = (round(cx, 1), round(cy, 1))
        coord_lookup[key] = gid
    TOL = 0.05
    for field, (dx, dy) in offsets.items():
        neighbours = []
        for cx, cy in zip(master_df["cx"], master_df["cy"]):
            target_x = cx + dx
            target_y = cy + dy
            found = NO_NEIGHBOUR

            #check nearby rounded candidates
            for xoff in (-0.1, 0, 0.1):
                for yoff in (-0.1, 0, 0.1):

                    key = (round(target_x + xoff, 1), round(target_y + yoff, 1))
                    gid = coord_lookup.get(key)

                    if gid is not None:
                        found = gid
                        break

                if found != NO_NEIGHBOUR:
                    break

            neighbours.append(found)
        master_df[field] = neighbours

    return master_df


def average_window(dem_array, rows, cols):
    """averages window around each hexagon center, returns average and touches_null flag"""
    n = len(rows)
    averages = np.full(n, np.nan, dtype=np.float32)
    touches_null = np.zeros(n, dtype=np.int8)
    nrows, ncols = dem_array.shape

    nodata_mask = (dem_array == -9999)
    valid_mask = ((dem_array > 0) & (dem_array != -9999))

    for i in range(n):
        r = rows[i]
        c = cols[i]
        r1 = max(0, r - 5)
        r2 = min(nrows, r + 5)
        c1 = max(0, c - 5)
        c2 = min(ncols, c + 5)

        if nodata_mask[r1:r2, c1:c2].any():
            touches_null[i] = 1

        valid = dem_array[r1:r2, c1:c2][valid_mask[r1:r2, c1:c2]]
        if valid.size:
            averages[i] = valid.mean()
    return averages, touches_null


def get_neighbour_dem_files(dem_folder, map_name):
    """Get list of DEM files for the 3x3 grid around the given map_name"""
    x = int(map_name[4:7])
    y = int(map_name[8:11])
    files = []
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            tif = (dem_folder / f"NEW_{x+dx:03d}_{y+dy:03d}.tif")
            if tif.exists():
                files.append(tif)
    return files


def process_dem_tiles(master_df, dem_folder):
    """by each mapsheet, merges the 3x3 DEM tiles, and average the 11x11 window around each hexagon center"""
    maps = sorted(master_df["map"].unique())
    master_df["touches_null"] = 0

    for map_name in maps:
        dem_files = get_neighbour_dem_files(dem_folder, map_name)

        #if len(dem_files) == 0:
        #    print("No DEMs found")
        #    continue
        datasets = [rasterio.open(f) for f in dem_files]
        mosaic, transform = merge(datasets, nodata=-9999)
        dem_array = mosaic[0]

        for ds in datasets:
            ds.close()
        mask = (master_df["map"] == map_name)

        rows, cols = rowcol(transform, master_df.loc[mask, "cx"].to_numpy(), master_df.loc[mask, "cy"].to_numpy())

        rows = np.asarray(rows)
        cols = np.asarray(cols)

        averages, touches_null = (average_window(dem_array, rows, cols))

        master_df.loc[mask, "ave100"] = np.where(np.isnan(averages), -9999, averages)
        master_df.loc[mask, "dem"] = (master_df.loc[mask, "ave100"] == -9999).astype(np.int8)
        master_df.loc[mask, "touches_null"] = touches_null

    return master_df


def create_edge_null_outputs(master_df, output_folder, filebase):
    """Create edge and null CSV outputs"""
    output_folder = Path(output_folder)
    master_df["edge"] = 0

    edges = master_df[(master_df["dem"] == 0) & (master_df["touches_null"] == 1)].copy()

    master_df.loc[edges.index, "edge"] = 1
    nulls = master_df[master_df["dem"] == 1].copy()
    for col in ["n1", "n2", "n3", "n4", "n5", "n6",]:
        edges[col] = edges[col].replace(NO_NEIGHBOUR, 0)
        nulls[col] = nulls[col].replace(NO_NEIGHBOUR, 0)

    edge_file = (output_folder / f"02_{filebase}_MasterEDGE.csv")
    null_file = (output_folder / f"02_{filebase}_MasterNULL.csv")

    def write_vb_csv(df, outfile):
        with open(outfile, "w") as f:
            f.write("Map, GlobalID, LocalID, DEM,Inside, HexID, cx, cy, n1, n2, n3, n4, n5, n6, ave100\n")
            for row in df.itertuples():
                f.write(
                    f"{row.map},"
                    f"{row.global_id:08d},"
                    f"{row.local_id:07d},"
                    f"{row.dem:02d},"
                    f"{row.inside:02d},"
                    f"{row.hex_id16},"
                    f"{row.cx:.4f},"
                    f"{row.cy:.4f},"
                    f"{row.n1:08d},"
                    f"{row.n2:08d},"
                    f"{row.n3:08d},"
                    f"{row.n4:08d},"
                    f"{row.n5:08d},"
                    f"{row.n6:08d},"
                    f"{row.ave100:.4f}\n"
                )

    write_vb_csv(edges, edge_file)
    write_vb_csv(nulls, null_file)


def write_masterhex_bin(master_df, output_file):
    """Write the master hex dataframe to a binary file"""
    fmt = "<11s hh ll 16s ddddd llllll hhh l hhh"
    rec_len = struct.calcsize(fmt)

    with open(output_file, "wb") as f:
        for row in master_df.itertuples(index=False):
            record = struct.pack(
                fmt,

                str(row.map)
                .ljust(11)[:11]
                .encode("ascii"),

                np.int16(row.inside),
                np.int16(row.dem),

                np.int32(row.global_id),
                np.int32(row.local_id),

                str(row.hex_id16)
                .ljust(16)[:16]
                .encode("ascii"),

                np.float64(row.cx),
                np.float64(row.cy),
                np.float64(row.sx),
                np.float64(row.sy),
                np.float64(row.ave100),

                np.int32(row.n1),
                np.int32(row.n2),
                np.int32(row.n3),
                np.int32(row.n4),
                np.int32(row.n5),
                np.int32(row.n6),

                np.int16(row.DOM),
                np.int16(row.RC),
                np.int16(row.Strahler),

                np.int32(row.Acc),

                np.int16(row.edge),
                np.int16(row.done),
                np.int16(row.status),
            )
            f.write(record)
    expected_size = len(master_df) * rec_len
    actual_size = Path(output_file).stat().st_size


def create_maplist_full(master_df, output_folder, filebase):
    """Create a CSV file with the full list of maps and their coordinates"""
    maps = sorted(master_df["map"].unique())
    rows = []

    for mapfile in maps:
        x = int(mapfile[4:7]) * 10000
        y = int(mapfile[8:11]) * 10000
        rows.append(
            [mapfile, x, y, 1, 1, 0, 0,])

    df = pd.DataFrame(rows, columns=[ "Mapfile", "x", "y", "DEM", "inside", "Low", "High",])

    outfile = (output_folder / f"_{filebase}_MapList_FULL.csv")

    df.to_csv(outfile, index=False)


def main():
    watershed = (sys.argv[1].upper().strip())

    root_folder = Path(fr"C:\Albers10k2m\SFM_{watershed}")
    base_folder = (root_folder / "0_Base")
    hex_folder = (root_folder / "_HEX")
    dem_folder = (root_folder / "_NEW")

    global LOG_FILE
    LOG_FILE = (base_folder /f"_{watershed}_Log.csv")
    log("SFM_pt02 HexConfig start")

    hex_files = sorted(hex_folder.glob("HEX_*_0400_pnts.csv"))

    #print("mergehex")
    log("SFM_pt02 MergeHex: start")
    master = merge_hexes(hex_files)
    log("SFM_pt02 MergeHex: finished " f"({len(master):,} hexes)")
    #print(f"merged {len(master):,} hexes")

    create_maplist_full(master, base_folder, watershed)

    log("SFM_pt02 Make trim grid: start")
    make_trim_grid(base_folder, root_folder, watershed)
    log("SFM_pt02 MergeHex: finished " f"({len(master):,} hexes)")

    log("SFM_pt02 setn1n6: start")
    # print("\nsetn1n6")
    master = set_n1_n6(master)
    log("SFM_pt02 setn1n6: finished")

    log("SFM_pt02 process dems: start")
    #print("\nprocessdems")
    master = process_dem_tiles(master, dem_folder)
    log("SFM_pt02 process dems: finished")

    # print("\ncreating edge and nulls")
    log("SFM_pt02 edge/nulls: start")
    create_edge_null_outputs(master, base_folder, watershed)

    for col in ["global_id", "local_id", "n1", "n2", "n3", "n4", "n5", "n6", "Acc", "inside", "dem", "DOM", "RC", "Strahler", "edge", "done", "status",]:
        master[col] = (master[col].fillna(0).astype(int))
    log("SFM_pt02 edge/nulls: finished")

    bin_file = (base_folder / f"00_{watershed}_MasterHex.bin")
    log(f"SFM_pt02 writing to {bin_file}")
    #print("\nwriting masterhex")
    write_masterhex_bin(master, bin_file)
    log("SFM_pt02 HexConfig finished")

if __name__ == "__main__":
    main()