
.DEFAULT_GOAL := default

src_dir := $(dir $(lastword $(MAKEFILE_LIST)))

c_src   := sc_print.c syscalls.c
cpp_src := rs_test.cpp

include $(inc_dir)/common.mk

# Benchmark configuration:
# BENCH=none   - functional test
# BENCH=cycles - one encoding, SCR1 cycles
# BENCH=time   - repeated encoding, host simulation time
BENCH ?= none
BENCH_ITERS ?= 10000


# MODE=SW software RS mul
# MODE=HW hardwar RS mul
MODE ?= SW

RISCV_CXX ?= $(patsubst %gcc,%g++,$(RISCV_GCC))

CXXFLAGS := $(FLAGS) $(EXT_CFLAGS) \
            -static -std=gnu++11 -fno-common \
            -fno-builtin-printf -DTCM=$(TCM) \
            -Wa,-march=rv32$(ARCH)_zicsr_zifencei \
            -march=rv32$(ARCH)_zicsr_zifencei \
            -mabi=$(ABI) \
            -DFLAGS_STR=\"$(FLAGS_STR)\" \
            $(ADD_CFLAGS) \
            -fno-exceptions -fno-rtti \
            -DBENCH_ITERS=$(BENCH_ITERS)

ifeq ($(BENCH),cycles)
    CXXFLAGS += -DBENCH_CYCLES
else ifeq ($(BENCH),time)
    CXXFLAGS += -DBENCH_TIME
else ifneq ($(BENCH),none)
    $(error Unknown BENCH mode: $(BENCH))
endif

ifeq ($(MODE),HW)
    CXXFLAGS += -DHW
else ifeq ($(MODE),SW)
    CXXFLAGS += -DSW
endif


cpp_objs := $(addprefix $(bld_dir)/,$(patsubst %.cpp,%.o,$(cpp_src)))

# Force recompilation when benchmark mode changes.
BENCH_STAMP := $(bld_dir)/.bench-$(BENCH)

$(BENCH_STAMP):
	mkdir -p $(bld_dir)
	rm -f $(bld_dir)/.bench-*
	touch $@

MODE_STAMP := $(bld_dir)/.mode-$(MODE)

$(MODE_STAMP):
	mkdir -p $(bld_dir)
	rm -f $(bld_dir)/.mode-*
	touch $@

$(bld_dir)/%.o: %.cpp $(BENCH_STAMP) $(MODE_STAMP)
	$(RISCV_CXX) $(CXXFLAGS) -c $(incs) $< -o $@

# Link C and C++ objects
$(bld_dir)/hello.elf: $(ld_script) $(c_objs) $(cpp_objs) $(asm_objs)
	$(RISCV_CXX) -o $@ $(asm_objs) $(c_objs) $(cpp_objs) \
	    -T $(ld_script) $(LDFLAGS)

.PHONY: default log_requested_tgt clean

default: log_requested_tgt \
         $(bld_dir)/hello.elf \
         $(bld_dir)/hello.hex \
         $(bld_dir)/hello.dump

log_requested_tgt:
	mkdir -p $(bld_dir)
	echo hello.hex > $(bld_dir)/test_info

clean:
	$(RM) $(c_objs) $(cpp_objs) $(asm_objs) \
	      $(bld_dir)/hello.elf \
	      $(bld_dir)/hello.hex \
	      $(bld_dir)/hello.dump \
	      $(bld_dir)/.bench-* \
	      $(bld_dir)/.mode-*
