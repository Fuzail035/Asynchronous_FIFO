# Asynchronous FIFO Design using Verilog HDL

## Overview

This project implements an **Asynchronous FIFO (First-In First-Out) memory** using Verilog HDL. It is designed to transfer data between two independent clock domains using separate write and read clocks.

The design uses Gray-code pointers and two-flip-flop synchronizers to safely transfer pointer information across clock domains.

## Key Features

- Independent write and read clock domains.
- Parameterized FIFO data width and depth.
- Binary pointers for memory addressing.
- Gray-code pointers for clock-domain crossing.
- Two-flip-flop synchronizers for pointer synchronization.
- Full and empty flag generation.
- Asynchronous active-low reset.
- Separate write and read pointer control logic.

## FIFO Architecture

The design consists of the following modules:

1. **Write Pointer Handler:** Controls the write pointer, generates the next binary and Gray-code pointers, and detects the FIFO full condition.

2. **Read Pointer Handler:** Controls the read pointer, generates the next binary and Gray-code pointers, and detects the FIFO empty condition.

3. **Two-Flip-Flop Synchronizer:** Synchronizes Gray-code pointers between the independent clock domains.

4. **FIFO Memory:** Stores data and supports write and read operations using the corresponding binary pointers.

5. **Asynchronous FIFO Top Module:** Integrates the memory, pointer handlers, and synchronizer modules.

## Working Principle

### Write Operation

- Data is written into the FIFO using the write clock (`wclk`).
- The write pointer increments when `w_en` is asserted and the FIFO is not full.
- The binary write pointer is converted into Gray code.
- The Gray-code write pointer is synchronized into the read clock domain.

### Read Operation

- Data is read from the FIFO using the read clock (`rclk`).
- The read pointer increments when `r_en` is asserted and the FIFO is not empty.
- The binary read pointer is converted into Gray code.
- The Gray-code read pointer is synchronized into the write clock domain.

### Full and Empty Detection

- **Full:** Detected by comparing the next Gray-code write pointer with the synchronized read pointer after inverting its two most significant bits.
- **Empty:** Detected when the next Gray-code read pointer matches the synchronized write pointer.

## Why Gray Code?

In asynchronous clock-domain crossing, binary pointers can change multiple bits during a single increment. If the receiving clock domain samples the pointer during a transition, it may capture an inconsistent value.

Gray code ensures that only one bit changes between consecutive pointer values. This reduces the risk of capturing an inconsistent multi-bit pointer during synchronization.

The two-flip-flop synchronizer further reduces the probability of metastability propagating into the receiving clock domain. It does not eliminate metastability entirely.

## Simulation and Verification

The design was simulated using **AMD Vivado** with independent write and read clocks.

The testbench exercises the following conditions:

- Initial FIFO empty condition.
- FIFO underflow check.
- FIFO write operations.
- FIFO full condition after filling the FIFO.
- FIFO overflow check.
- FIFO read operations.
- FIFO empty condition after draining the FIFO.

### Console Results

![Console Results](simulation/console_result.png)

### Waveform Analysis

**Waveform 1**

![Waveform 1](simulation/waveform1.png)

**Waveform 2**

![Waveform 2](simulation/waveform2.png)

**Waveform 3**

![Waveform 3](simulation/waveform3.png)

## Tools and Technologies

- **Hardware Description Language:** Verilog HDL
- **Simulation Tool:** AMD Vivado
- **Concepts:** Asynchronous FIFO, Gray Code, Clock Domain Crossing (CDC), Pointer Synchronization, Full and Empty Detection

## Repository Structure

```text
Asynchronous-FIFO/
│
├── RTL/
│   ├── async_fifo.v
│   ├── wrptr_handler.v
│   ├── rdptr_handler.v
│   ├── cdc_2ff_sync.v
│   └── fifo_memo.v
│
├── Testbench/
│   └── async_fifo_full_empty_TB.v
│
├── simulation/
│   ├── console_result.png
│   ├── waveform1.png
│   ├── waveform2.png
│   └── waveform3.png
│
└── README.md
```

## Conclusion

This project demonstrates the design of an asynchronous FIFO using Gray-code pointer synchronization and independent clock domains. It covers fundamental concepts of clock-domain crossing, FIFO pointer management, and full/empty flag generation.
