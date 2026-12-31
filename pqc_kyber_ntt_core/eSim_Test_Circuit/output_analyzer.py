#!/usr/bin/env python3
import sys
import re
import struct
import traceback

# ---------- configuration ----------
THRESHOLD         = 2.5
TCLK_NS           = 20.0  # Clock is 50 MHz (20 ns period)
OUT_VALID_PATTERN = r"dout_valid"
OUT_WORD_PATTERN  = r"dout\[?(\d+)\]?\b"

# ---------- python reference model ----------
Q, N = 3329, 256
N_PRIME = 3327
zetas = [2285,2571,2970,1812,1493,1422,287,202,3158,622,1577,182,962,2127,1855,1468,
         573,2004,264,383,2500,1458,1727,3199,2648,1017,732,608,1787,411,3124,1758,
         1223,652,2777,1015,2036,1491,3047,1785,516,3321,3009,2663,1711,2167,126,1469,
         2476,3239,3058,830,107,1908,3082,2378,2931,961,1821,2604,448,2264,677,2054,
         2226,430,555,843,2078,871,1550,105,422,587,177,3094,3038,2869,1574,1653,
         3083,778,1159,3182,2552,1483,2727,1119,1739,644,2457,349,418,329,3173,3254,
         817,1097,603,610,1322,2044,1864,384,2114,3193,1218,1994,2455,220,2142,1670,
         2144,1799,2051,794,1819,2475,2459,478,3221,3021,996,991,958,1869,1522,1628]

def mont_mul(a, b):
    p = a * b
    m = (p & 0xFFFF) * N_PRIME & 0xFFFF
    t = (p + m * Q) >> 16
    if t >= Q: t -= Q
    return t

def ntt_ref(poly):
    r = poly[:]
    for s in range(7):
        L = 128 >> s
        for si in range(256 // (2 * L)):
            z = zetas[(1 << s) + si]
            base = si * 2 * L
            for ji in range(L):
                j = base + ji
                a, b = r[j], r[j + L]
                t = mont_mul(z, b)
                r[j]     = (a + t) % Q
                r[j + L] = (a - t) % Q
    return r

# The static input in our eSim schematic is tied to 1 (din = 12'b001)
EXPECTED = {"all_ones": ntt_ref([1] * 256)}

# ---------- rawfile parsing ----------
def parse_rawfile(path):
    with open(path, "rb") as f:
        raw = f.read()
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
        raise ValueError("Not an ngspice rawfile")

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
            if s.startswith("Values:") or s.startswith("Binary:"): break
            parts = s.split()
            if len(parts) >= 2: names.append(parts[1])

    if nvars != len(names): nvars = len(names)
    data = [[0.0]*nvars for _ in range(npoints)]

    if binary:
        stride = 16 if "complex" in flags else 8
        for i in range(npoints):
            base = i * nvars * stride
            for j in range(nvars):
                (val,) = struct.unpack_from("<d", payload, base + j*8)
                data[i][j] = val
    else:
        tokens = payload.split()
        idx = 0
        for i in range(npoints):
            idx += 1
            for j in range(nvars):
                data[i][j] = float(tokens[idx])
                idx += 1
    return names, data

def find_vectors(names):
    out_valid, out_words = None, {}
    for i, name in enumerate(names):
        inner = name[2:-1] if (name.startswith("v(") and name.endswith(")")) else name
        if inner.startswith("net__"): continue
        if re.search(OUT_VALID_PATTERN, inner, re.IGNORECASE): out_valid = i
        m = re.search(OUT_WORD_PATTERN, inner)
        if m: out_words[int(m.group(1))] = i
    return out_valid, out_words

# ---------- main ----------
def main():
    if len(sys.argv) < 2:
        print("Usage: python output_analyzer.py <rawfile> [mode] [--verbose]")
        return

    rawfile = sys.argv[1]
    mode = "all_ones"
    verbose = False
    
    for arg in sys.argv[2:]:
        if arg in ("--verbose", "-v"): verbose = True
        elif arg == "--list": mode = "--list"
        else: mode = arg

    print(f"[*] Reading {rawfile}...", flush=True)
    names, data = parse_rawfile(rawfile)
    npoints = len(data)
    t_idx = 0 # Assuming time is the first vector
    
    print(f"[*] {len(names)} vectors, {npoints} points.", flush=True)

    if mode == "--list":
        for n in names: print(f"  {n}")
        return

    ov_idx, ow_idxs = find_vectors(names)
    if ov_idx is None:
        print(f"[!] ERROR: No dout_valid signal found.")
        return

    ov_sig = [data[i][ov_idx] for i in range(npoints)]
    rises = [i for i in range(1, npoints) if ov_sig[i] >= THRESHOLD and ov_sig[i-1] < THRESHOLD]
    
    print(f"[*] Found {len(rises)} dout_valid pulse(s).", flush=True)
    if not rises: return

    samples = []
    for r in rises:
        f = r + 1
        while f < npoints and ov_sig[f] >= THRESHOLD: f += 1
            
        t_r = data[r][t_idx] * 1e9
        dur = (data[f][t_idx] * 1e9) - t_r
        n_words = int(round(dur / TCLK_NS))
        
        print(f"[*] Pulse at {t_r:.1f} ns, duration {dur:.1f} ns -> extracting {n_words} words.\n", flush=True)

        for k in range(n_words):
            # Sample at 75% of the cycle (15ns) to avoid DAC transitions
            target = t_r + (k * TCLK_NS) + 15.0
            best_i = min(range(npoints), key=lambda i: abs((data[i][t_idx]*1e9) - target))
            
            w = 0
            bits_list = [0] * 12
            for bit in range(12):
                if bit in ow_idxs and data[best_i][ow_idxs[bit]] >= THRESHOLD:
                    w |= (1 << bit)
                    bits_list[bit] = 1
            samples.append((data[best_i][t_idx]*1e9, w))

            if verbose:
                bin_str = "".join(str(b) for b in reversed(bits_list))
                print(f"    [Verbose] Word {k} @ {data[best_i][t_idx]*1e9:.1f} ns | Bin: {bin_str} | Dec: {w}")

    expected = EXPECTED.get(mode.lower(), [])
    print(f"\nMode: {mode} -> {len(expected)} expected words\n")
    print(f"{'#':<3} {'time(ns)':<12} {'got word':<10} {'expected':<10} status")
    print("-" * 60)

    ok = 0
    for k, (t_ns, w) in enumerate(samples):
        exp = expected[k] if k < len(expected) else None
        status = "?" if exp is None else ("PASS" if w == exp else "FAIL")
        if status == "PASS": ok += 1
        
        # Print EVERY word, no truncation
        exp_str = f"{exp}" if exp is not None else "-"
        print(f"{k:<3} {t_ns:<12.1f} {w:<10} {exp_str:<10} {status}")

    print("-" * 60)
    if expected:
        total = min(len(samples), len(expected))
        print(f"Result: {ok}/{total} words match")
        if ok == total:
            print("*** ALL WORDS PASS ***")
        else:
            print("*** MISMATCH ***")

if __name__ == "__main__":
    try:
        main()
    except Exception as e:
        print("\n[!] CRITICAL ERROR:")
        traceback.print_exc()
        input("Press Enter to exit...")