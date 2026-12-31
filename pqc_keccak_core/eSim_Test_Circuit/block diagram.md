# Keccak / SHA-3 / SHAKE Cryptographic Core

**IP Name:** `dsp_keccak_sha3_core`  
**Category:** Digital / Cryptographic Hash Accelerator  
**Language:** Verilog-2001 (Synthesis and Simulation subset)  
**Standard:** NIST FIPS 202  
**Target:** Technology-agnostic RTL, eSim/NgVeri Mixed-Signal Flow

---

## 1. Project Overview

This project implements a high-performance, multi-mode hardware accelerator for the **Keccak** cryptographic engine. It implements the **Sponge Construction**, providing full support for the NIST-standardized **SHA-3** (SHA3-256, SHA3-512) hashing algorithms and the **SHAKE** (SHAKE128, SHAKE256) Extendable Output Functions (XOF).

This IP is a mandatory building block for Post-Quantum Cryptography (PQC) systems (e.g., CRYSTALS-Kyber and Dilithium), where it is used as the entropy engine to expand random seeds into pseudorandom matrices.

### Supported Modes
| Mode | `mode[1:0]` | Rate (Bytes) | Output Type | Domain Separator |
|:---|:---:|:---:|:---|:---:|
| **SHA3-256** | `2'd0` | 136 | Fixed (32 bytes) | `0x06` |
| **SHA3-512** | `2'd1` | 72 | Fixed (64 bytes) | `0x06` |
| **SHAKE128** | `2'd2` | 168 | Extendable (XOF) | `0x1F` |
| **SHAKE256** | `2'd3` | 136 | Extendable (XOF) | `0x1F` |

---

## 2. Why Sponge Architecture? (Novelty)

Classical algorithms like SHA-256 use a **Merkle-Damgård "funnel"** architecture. They compress data into a fixed 256-bit output. They cannot generate infinite randomness and are vulnerable to length-extension attacks.

This project uses a **Sponge Architecture**:
*   It absorbs data into a massive **1600-bit internal state** (a 5x5 grid of 64-bit lanes).
*   It separates the state into a **Rate** (exposed to I/O) and a **Capacity** (hidden cryptographic shield).
*   Because the state is never destroyed, it can *squeeze* out an infinite stream of pseudo-random data (SHAKE). 
*   **Hardware Efficiency:** The same physical logic gates can run any of the four NIST algorithms by simply changing the `mode` pins, which dynamically adjusts the sponge's absorption rate and padding.

---

## 3. Architecture

The IP is structured as a modular, five-stage pipeline. The block diagram below shows how the modules interact:

```mermaid
graph TD
    %% External Interfaces
    IN_BYTE([in_byte / in_valid / in_last]) --> PAD
    MODE_CTRL([mode]) --> PAD
    MODE_CTRL --> SPONGE
    START([start]) --> SPONGE
    
    %% Top Level Module
    subgraph keccak_top [keccak_top.v]
        
        %% Padder
        PAD[keccak_pad.v<br/>NIST Padding & Domain Sep<br/>0x06 = SHA3, 0x1F = SHAKE]
        
        %% Sponge Engine
        SPONGE[keccak_sponge.v<br/>Sponge FSM<br/>Absorb / Squeeze Phase]
        
        %% Permutation Controller
        F1600[keccak_f1600.v<br/>24-Round Controller<br/>Round Constant LUT]
        
        %% Math Engine
        ROUND[keccak_round.v<br/>Combinational Datapath<br/>Theta, Rho, Pi, Chi, Iota]
        
        %% Internal Connections
        PAD -- "Padded Blocks" --> SPONGE
        SPONGE -- "1600-bit State" --> F1600
        F1600 -- "Start Permutation" --> ROUND
        ROUND -- "Scrambled State" --> F1600
        F1600 -- "Permutation Done" --> SPONGE
    end
    
    %% Outputs
    SPONGE --> OUT_WORD([out_word / out_valid / done])