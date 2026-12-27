#!/usr/bin/env python3
"""
keccak_output_analyzer.py

Parse an eSim/ngspice rawfile from the Keccak core simulation:
  - Normalizes Windows/Unix line endings in ASCII rawfiles
  - Ignores digital wrapper nets (net__u1_out_word...) and reads DAC outputs
  - Finds the out_valid level pulse, calculates duration / clock period
  - Samples each 64-bit word during the pulse
  - Reconstructs and compares against NIST KAT values
  - Supports --verbose to show intermediate bit/voltage reconstruction
"""

import sys
import re
import struct

# ---------- configuration ----------
THRESHOLD         = 2.5                    # V, DAC high/low decision
TCLK_NS           = 10.0                   # Clock period in ns
OUT_VALID_PATTERN = r"out_valid"           # substring, case-insensitive
OUT_WORD_PATTERN  = r"out_word\[?(\d+)\]?\b" # matches out_word0 and out_word[0]
TIME_VECTOR_NAME  = "time"

EXPECTED = {
    "sha3-256": [
        0xB225E24FA75D983A, 0xBD90D36B2D175C04,
        0x5B529D3E6E085F85, 0x3215431145E2BF46,
    ],
    "sha3-512": [
        0x8A16571A0B8551B7, 0x6E096B4B92CD9356,
        0x0DF744748221F608, 0x2E71D240025D4F88,
        0xC9F32A19E916E110, 0x4093E34776C57E1A,
        0xA5D508F44C0B3457, 0xF053EC4E27F89265,
    ],
    "shake128": [
        0x7D828FE8A42B9C7F, 0x3E85057650456061,
    ],
    "shake256": [
        0x138DA80B2BDDB946, 0x24EB3E74EB3F3B23,
        0x821BB862EA52CD3F, 0x2F76D56E64270CB5,
    ],
}

# ---------- rawfile parsing ----------
def parse_rawfile(path):
    with open(path, "rb") as f:
        raw = f.read()

    # Normalize CRLF -> LF for header detection
    raw = raw.replace(b"\r\n", b"\n")

    if b"Binary:\n" in raw:
        hdr_end = raw.index(b"Binary:\n") + len(b"Binary:\n")
        header  = raw[:hdr_end].decode("utf-8", errors="replace")
        payload = raw[hdr_end:]
        binary  = True
    elif b"Values:\n" in raw:
        hdr_end = raw.index(b"Values:\n") + len(b"Values:\n")
        header  = raw[:hdr_end].decode("utf-8", errors="replace")
        payload = raw[hdr_end:]
        binary  = False
    else:
        raise ValueError("Not an ngspice rawfile (no Binary:/Values: marker)")

    nvars, npoints, flags = 0, 0, "real"
    for line in header.splitlines():
        if   line.startswith("No. Variables:"): nvars   = int(line.split(":",1)[1])
        elif line.startswith("No. Points:"):    npoints = int(line.split(":",1)[1])
        elif line.startswith("Flags:"):         flags   = line.split(":",1)[1].strip().lower()

    names, in_vars = [], False
    for line in header.splitlines():
        s = line.strip()
        if s.startswith("Variables:"):
            in_vars = True
            continue
        if in_vars:
            if s.startswith("Values:") or s.startswith("Binary:"):
                break
            parts = s.split()
            if len(parts) >= 2: 
                names.append(parts[1])

    if nvars != len(names): 
        nvars = len(names)

    data = [[0.0]*nvars for _ in range(npoints)]

    if binary:
        is_complex = "complex" in flags
        stride = 16 if is_complex else 8
        for i in range(npoints):
            base = i * nvars * stride
            for j in range(nvars):
                if is_complex:
                    re_, _ = struct.unpack_from("<dd", payload, base + j*16)
                    data[i][j] = re_
                else:
                    (val,) = struct.unpack_from("<d", payload, base + j*8)
                    data[i][j] = val
    else:
        tokens = payload.split()
        idx = 0
        for i in range(npoints):
            idx += 1 # skip point index
            for j in range(nvars):
                data[i][j] = float(tokens[idx])
                idx += 1

    return names, data

# ---------- helpers ----------
def find_vectors(names):
    out_valid, out_words = None, {}
    for i, name in enumerate(names):
        s = name.strip()
        inner = s[2:-1] if (s.startswith("v(") and s.endswith(")")) else s
        
        # Ignore internal NgVeri nets (1V/0V digital logic)
        if inner.startswith("net__"):
            continue
            
        if re.search(OUT_VALID_PATTERN, inner, re.IGNORECASE):
            out_valid = i
        m = re.search(OUT_WORD_PATTERN, inner)
        if m: 
            out_words[int(m.group(1))] = i
    return out_valid, out_words

def find_time_vector(names):
    for i, n in enumerate(names):
        if n.lower() == TIME_VECTOR_NAME: 
            return i
    return 0

# ---------- main ----------
def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return

    rawfile = sys.argv[1]
    mode    = sys.argv[2] if len(sys.argv) > 2 else "sha3-256"
    
    # Check for verbose flag
    verbose = False
    if "--verbose" in sys.argv or "-v" in sys.argv:
        verbose = True

    print(f"Reading {rawfile}")
    names, data = parse_rawfile(rawfile)
    npoints = len(data)
    nvars = len(names)
    t_idx = find_time_vector(names)
    
    t0 = data[0][t_idx]*1e9
    t1 = data[-1][t_idx]*1e9
    print(f"  {nvars} vectors, {npoints} points")
    print(f"  time span: {t0:.1f} ns .. {t1:.1f} ns")

    if mode == "--list":
        print("\nAvailable vectors:")
        for n in names: print(f"  {n}")
        return

    ov_idx, ow_idxs = find_vectors(names)
    
    if ov_idx is None:
        print(f"\nERROR: no out_valid signal matched '{OUT_VALID_PATTERN}'")
        print("Use --list to see available vectors.")
        return

    missing = [b for b in range(64) if b not in ow_idxs]
    if missing:
        print(f"WARNING: {len(missing)}/64 out_word bits missing: {missing[:8]}...")
    else:
        print(f"out_word[*] : all 64 bits found (DAC nodes)")

    # Find out_valid rising edges
    ov_sig = [data[i][ov_idx] for i in range(npoints)]
    rises = [i for i in range(1, npoints) if ov_sig[i] >= THRESHOLD and ov_sig[i-1] < THRESHOLD]
    
    print(f"\nSqueeze phases (out_valid rising edges): {len(rises)}")
    if not rises:
        print("No rising edges. Check out_valid DAC / bridge.")
        return

    samples = []  # list of (sample_time_ns, word)
    
    for r in rises:
        # Find falling edge to determine pulse width
        f = r + 1
        while f < npoints and ov_sig[f] >= THRESHOLD:
            f += 1
            
        t_r = data[r][t_idx] * 1e9
        t_f = data[f][t_idx] * 1e9 if f < npoints else t1
        dur = t_f - t_r
        n_words = int(round(dur / TCLK_NS))
        
        print(f"  pulse at {t_r:.1f} ns, duration {dur:.1f} ns -> {n_words} words")

        # Sample in the middle of each clock cycle within the pulse
        for k in range(n_words):
            target = t_r + (k + 0.5) * TCLK_NS
            # Find nearest timepoint index
            best_i = min(range(npoints), key=lambda i: abs((data[i][t_idx]*1e9) - target))
            
            w = 0
            bits_list = [0] * 64
            
            for bit in range(64):
                if bit in ow_idxs and data[best_i][ow_idxs[bit]] >= THRESHOLD:
                    w |= (1 << bit)
                    bits_list[bit] = 1
                    
            samples.append((data[best_i][t_idx]*1e9, w))

            # --- VERBOSE INTERMEDIATE RESULTS ---
            if verbose:
                # Construct binary string (MSB -> LSB for readability)
                bin_str = "".join(str(b) for b in reversed(bits_list))
                print(f"\n    [Verbose] Word {k} sampled at t = {data[best_i][t_idx]*1e9:.1f} ns")
                print(f"    Binary : {bin_str[:32]} {bin_str[32:]}")
                print(f"    Hex    : 0x{w:016X}")
                
                # Show raw analog voltages for a few specific bits
                if 0 in ow_idxs and 63 in ow_idxs:
                    v0  = data[best_i][ow_idxs[0]]
                    v63 = data[best_i][ow_idxs[63]]
                    print(f"    Analog : out_word[0] = {v0:.2f}V | out_word[63] = {v63:.2f}V")

    expected = EXPECTED.get(mode.lower(), [])
    print(f"\nMode: {mode}  ->  {len(expected)} expected words\n")
    print(f"{'#':<3} {'time(ns)':<12} {'got word':<18} {'expected':<18} status")
    print("-" * 70)

    ok = 0
    for k, (t_ns, w) in enumerate(samples):
        exp = expected[k] if k < len(expected) else None
        status = "?" if exp is None else ("PASS" if w == exp else "FAIL")
        if status == "PASS": ok += 1
        exp_str = f"{exp:016X}" if exp is not None else "-"*16
        print(f"{k:<3} {t_ns:<12.1f} {w:016X}       {exp_str}       {status}")

    print()
    if expected:
        total = min(len(samples), len(expected))
        print(f"Result: {ok}/{total} words match")
        if ok == total == len(expected):
            print("*** ALL WORDS PASS ***")
        else:
            print("*** MISMATCH ***")
            if len(samples) != len(expected):
                print(f"  word count: got {len(samples)}, expected {len(expected)}")
            else:
                print("  -> word count OK but values wrong, check in_last PWL or port order")

if __name__ == "__main__":
    main()