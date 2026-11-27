#/bin/python3
from dataclasses import dataclass

OUTPUT_FILE = "notes.mif"

INPUT_FILE = "notes.not"

NOTES = {
    "R": 0,
    "C4": 191110,
    "C#4": 180388,
    "D4": 170265,
    "D4#": 160705,
    "E4": 151685,
    "F4": 143172,
    "F4#": 135139,
    "G4": 127551,
    "G#4": 120395,
    "A5": 113636,
    "A#5": 107259,
    "B5": 101239
}

@dataclass
class Note:
    tone: int
    time: int
    shape: int

    def from_str(s: str, bpm: int):
        note, beat = s.split()
        return Note(NOTES[note], int(60000 / (bpm * int(beat))), 1)

    def to_word(self):
        assert self.tone.bit_length() <= 20
        assert self.time.bit_length() <= 10
        assert self.shape.bit_length() <= 2
        whole_bits = (self.shape << 30) + (self.time << 20) + self.tone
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
