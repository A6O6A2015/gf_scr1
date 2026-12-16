
#include <stdint.h>
#include <string.h>

extern "C" {
#include "sc_print.h"
}

#include "reed-solomon/rs.hpp"

#ifndef BENCH_ITERS
#define BENCH_ITERS 10000
#endif

static inline uint64_t read_mcycle()
{
    uint32_t hi1, lo, hi2;

    do {
        asm volatile("csrr %0, mcycleh" : "=r"(hi1));
        asm volatile("csrr %0, mcycle"  : "=r"(lo));
        asm volatile("csrr %0, mcycleh" : "=r"(hi2));
    } while (hi1 != hi2);

    return ((uint64_t)hi1 << 32) | lo;
}

int main()
{
    RS::ReedSolomon<8, 4> rs;

    uint8_t original[8] = {
        0x01, 0x02, 0x03, 0x04,
        0x05, 0x06, 0x07, 0x08
    };

    uint8_t ecc[4] = {};
    uint8_t corrupted_msg[8];
    uint8_t decoded[8] = {};

#if defined(BENCH_CYCLES)

    uint64_t start = read_mcycle();

    rs.EncodeBlock(original, ecc);

    uint64_t end = read_mcycle();
    uint64_t cycles = end - start;

    sc_printf("Benchmark: single encoding\n");
    sc_printf("Cycles low:  %u\n", (uint32_t)cycles);
    sc_printf("Cycles high: %u\n", (uint32_t)(cycles >> 32));
#elif defined(BENCH_TIME)
    rs.EncodeBlock(original, ecc);
    volatile uint32_t checksum = 0;
    sc_printf("Benchmark: repeated encoding\n");
    sc_printf("Iterations: %u\n", (uint32_t)BENCH_ITERS);

    for (uint32_t i = 0; i < BENCH_ITERS; i++) {
        rs.EncodeBlock(original, ecc);
        checksum += ecc[i % 4];
    }
#else
    rs.EncodeBlock(original, ecc);
    memcpy(corrupted_msg, original, 8);
    corrupted_msg[1] ^= 0x55;
    corrupted_msg[5] ^= 0xAA;

    int status = rs.DecodeBlock(
        corrupted_msg,
        ecc,
        decoded
    );

    sc_printf("Decode status: %d\n", status);

    bool ok = (status == 0);

    for (int i = 0; i < 8; i++) {
        if (decoded[i] != original[i]) {
            ok = false;
        }
    }

    sc_printf("RS test: %s\n", ok ? "PASS" : "FAIL");

    return ok ? 0 : 1;

#endif

    return 0;
}
