#include "sc_print.h"
#include <stdint.h>
#include <inttypes.h>

#define ADD8_BASE   0x40000000UL
#define REG_A       (*(volatile uint32_t *)(ADD8_BASE + 0x0))
#define REG_B       (*(volatile uint32_t *)(ADD8_BASE + 0x4))
#define REG_RESULT  (*(volatile uint32_t *)(ADD8_BASE + 0x8))

uint16_t add8(uint8_t a, uint8_t b) {
    REG_A = a;
    REG_B = b;
    return (uint16_t)REG_RESULT;
}

int main()
{
    int a=1;
    int b=2;
    uint16_t r = add8(200, 100);
    sc_printf("qwerqwer\n");
    sc_printf("Dec: %u\n", (unsigned)r);
    sc_printf("qwerqwer\n");
    return 0;
}
