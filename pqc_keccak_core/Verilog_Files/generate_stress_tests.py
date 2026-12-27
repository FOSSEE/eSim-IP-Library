#!/usr/bin/env python3
import hashlib
import random
import os

def get_words(b):
    return [int.from_bytes(b[i:i+8], "little") for i in range(0, len(b), 8)]

def generate():
    random.seed(42) # For reproducibility
    modes = [
        (0, "sha3_256", 4),   # mode 0: SHA3-256 (4 words)
        (1, "sha3_512", 8),   # mode 1: SHA3-512 (8 words)
        (2, "shake_128", 6),  # mode 2: SHAKE128 (6 words = 48 bytes)
        (3, "shake_256", 10)  # mode 3: SHAKE256 (10 words = 80 bytes)
    ]
    
    filename = "stress_vectors.txt"
    with open(filename, "w") as f:
        # Header: NUM_TESTS
        f.write("50\n")
        
        for i in range(50):
            mode, name, sq_words = random.choice(modes)
            length = random.randint(0, 300)
            data = bytes([random.randint(0, 255) for _ in range(length)])
            
            if mode == 0: expected = hashlib.sha3_256(data).digest()
            elif mode == 1: expected = hashlib.sha3_512(data).digest()
            elif mode == 2: expected = hashlib.shake_128(data).digest(sq_words * 8)
            elif mode == 3: expected = hashlib.shake_256(data).digest(sq_words * 8)
            
            exp_words = get_words(expected)
            
            # Format: mode length sq_words byte1 byte2 ... word1 word2 ...
            f.write(f"{mode} {length} {sq_words} ")
            for b in data:
                f.write(f"{b:02X} ")
            for w in exp_words:
                f.write(f"{w:016X} ")
            f.write("\n")
            
    print(f"Generated {filename} with 50 stress test vectors.")

if __name__ == "__main__":
    generate()