"""The thirteen older long rooms again, with the brush of brush.py (Claude, 2026-12-24).
Usage: python3 old_rooms.py OUTDIR [room ...]. Paintings that were already approved are laid in untouched."""
import sys, pathlib
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]/"long-rooms"))
import build_rooms as rooms, brush
rooms.Wall = brush.Wall; rooms.OUT = pathlib.Path(sys.argv[1])
def go(name): rooms.make(name)
if __name__ == "__main__":
    from multiprocessing import Pool
    rooms.OUT.mkdir(parents=True,exist_ok=True)
    with Pool(3) as pool: pool.map(go,sys.argv[2:] or list(rooms.PLANS),chunksize=1)
