#/bin/python3
from dataclasses import dataclass

OUTPUT_FILE = "notes.mif"
INPUT_FILE = "notes.tim"

@dataclass
class Note:
    col:   int
    speed: int
    time:  int

    def from_str(s: str, bpm: int):
        col, speed, beat = s.split()
        return Note(int(col), int(speed), int(60000 / (bpm * int(beat))))

    def to_word(self):
        assert self.col.bit_length() <= 2
        assert self.speed.bit_length() <= 8
        assert self.time.bit_length() <= 16
        whole_bits = (self.col << 24) + (self.speed << 16) + self.time
        return whole_bits

def write_mif(words):
    depth = len(words)
    width = 32;
    with open(OUTPUT_FILE, 'w') as f:
        f.write(f"DEPTH = {depth};\n")
        f.write(f"WIDTH = {width};\n")
        f.write("ADDRESS_RADIX = HEX;\n")
        f.write("DATA_RADIX = HEX;\n")
        f.write("CONTENT BEGIN\n")
        for i, w in enumerate(words):
            f.write(f"{i:X} : {w:08X};\n")
        f.write("END;\n")

def main():
    lines = []
    with open(INPUT_FILE, 'r') as f:
        lines = f.readlines()
    bpm = int(lines[0])
    notes = [Note.from_str(line, bpm) for line in lines[1:]]
    words = [note.to_word() for note in notes]
    write_mif(words)

if __name__ == "__main__":
    main()
