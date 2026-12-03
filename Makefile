# 第1回は，全員が同じISA，ABI，最適化条件で生成物を観察する．
# 配布物は xPack GNU RISC-V Embedded GCC 15.2.0-1 を使用する．
# gccの表示は上流版15.2.0であり，配布改訂番号「-1」は表示されない．
# 配布改訂番号はREADMEの指定アーカイブとSHA-256で確認する．
.DEFAULT_GOAL := help
.DELETE_ON_ERROR:
.SUFFIXES:

override PACKAGE := xpack-riscv-none-elf-gcc-15.2.0-1
override QEMU_PACKAGE := xpack-qemu-riscv-9.2.4-1
override GCC_PROGRAMS := riscv-none-elf-gcc riscv-none-elf-objdump riscv-none-elf-gdb
override QEMU_PROGRAM := qemu-system-riscv32

ifeq ($(OS),Windows_NT)
override SHELL := cmd.exe
.SHELLFLAGS := /d /c
EXE := .exe
NULL_DEVICE := NUL
PROBE_C := echo int compsys_probe = 1;
FAIL := exit /b 1
EXPLICIT_PARENT := $(subst \,/,$(COMPSYS_TOOLS))
STANDARD_PARENT := $(subst \,/,$(USERPROFILE))/compsys-tools

# 指定された実行ファイルがそろったディレクトリの絶対パスを返す．
find_bin = $(subst \,/,$(shell cd /d "$(1)" 2>NUL && $(foreach exe,$(2),if exist "$(exe).exe") cd))
bin_parent = $(subst \,/,$(shell cd /d "$(1)/.." && cd))

# WindowsのPATHには空白やドライブ文字が入るため，セミコロン単位で調べる．
define find_path_bin
$(shell powershell.exe -NoProfile -NonInteractive -Command \
  "foreach ($$entry in ($$env:Path -split ';')) { \
    if (-not $$entry) { continue }; \
    try { $$dir = [IO.Path]::GetFullPath($$entry.Trim([char]34)) } catch { continue }; \
    $$complete = $$true; \
    foreach ($$program in ('$(1)' -split ' ')) { \
      if (-not [IO.File]::Exists([IO.Path]::Combine($$dir, $$program + '.exe'))) { $$complete = $$false; break } \
    }; \
    if ($$complete) { \
      [Console]::WriteLine($$dir.Replace([char]92,[char]47)); break \
    } \
  }")
endef
else
override SHELL := /bin/sh
.SHELLFLAGS := -c
EXE :=
NULL_DEVICE := /dev/null
PROBE_C := printf '%s\n' 'int compsys_probe = 1;'
FAIL := exit 1
EXPLICIT_PARENT := $(COMPSYS_TOOLS)
STANDARD_PARENT := $(HOME)/compsys-tools

# サブシェル内で移動し，すべてのプログラムが実行可能なら絶対パスを返す．
sh_quote = '$(subst ','"'"',$(1))'
define probe_bin
probe() ( \
  CDPATH= cd -P "$$1" 2>/dev/null || exit 1; \
  for tool in $(1); do \
    file=./$$tool; \
    test -f "$$file" && test -x "$$file" || exit 1; \
  done; \
  pwd -P \
)
endef
find_bin = $(shell $(call probe_bin,$(2)); probe $(call sh_quote,$(1)))
bin_parent = $(shell CDPATH= cd -P $(call sh_quote,$(1)/..) && pwd -P)

# 空のPATH成分はカレントディレクトリを指す．空白では分割しない．
define find_path_bin
$(shell $(call probe_bin,$(1)); \
  rest=$$PATH:; \
  while test -n "$$rest"; do \
    entry=$${rest%%:*}; rest=$${rest#*:}; \
    if probe "$${entry:-.}"; then break; fi; \
  done)
endef
endif

# パッケージごとに明示配置，ホームの標準配置，PATHの順で調べる．
explicit_bin = $(if $(strip $(EXPLICIT_PARENT)),$(call find_bin,$(EXPLICIT_PARENT)/$(1)/bin,$(2)))
standard_bin = $(if $(1),,$(call find_bin,$(STANDARD_PARENT)/$(2)/bin,$(3)))
select_bin = $(or $(1),$(2),$(call find_path_bin,$(3)))
source_name = $(if $(1),COMPSYS_TOOLS,$(if $(2),home/compsys-tools,PATH))

ifneq ($(filter-out help clean check-qemu,$(MAKECMDGOALS)),)
GCC_EXPLICIT := $(call explicit_bin,$(PACKAGE),$(GCC_PROGRAMS))
GCC_STANDARD := $(call standard_bin,$(GCC_EXPLICIT),$(PACKAGE),$(GCC_PROGRAMS))
override RISCV_BIN := $(call select_bin,$(GCC_EXPLICIT),$(GCC_STANDARD),$(GCC_PROGRAMS))
override TOOLCHAIN_SOURCE := $(call source_name,$(GCC_EXPLICIT),$(GCC_STANDARD))
ifneq ($(RISCV_BIN),)
override RISCV_TOOLCHAIN_ROOT := $(call bin_parent,$(RISCV_BIN))
endif
endif

ifneq ($(filter check check-qemu trace-example,$(MAKECMDGOALS)),)
QEMU_EXPLICIT := $(call explicit_bin,$(QEMU_PACKAGE),$(QEMU_PROGRAM))
QEMU_STANDARD := $(call standard_bin,$(QEMU_EXPLICIT),$(QEMU_PACKAGE),$(QEMU_PROGRAM))
override QEMU_BIN := $(call select_bin,$(QEMU_EXPLICIT),$(QEMU_STANDARD),$(QEMU_PROGRAM))
override QEMU_SOURCE := $(call source_name,$(QEMU_EXPLICIT),$(QEMU_STANDARD))
endif

override RISCV_GCC := $(RISCV_BIN)/riscv-none-elf-gcc$(EXE)
override RISCV_OBJDUMP := $(RISCV_BIN)/riscv-none-elf-objdump$(EXE)
override RISCV_GDB := $(RISCV_BIN)/riscv-none-elf-gdb$(EXE)
override RISCV_QEMU := $(QEMU_BIN)/$(QEMU_PROGRAM)$(EXE)
override TARGET_FLAGS := -march=rv32i -mabi=ilp32 -mstrict-align
override COURSE_CFLAGS := $(TARGET_FLAGS) -O1 -std=c11 -Wall -Wextra -fno-pic -fno-pie -fno-asynchronous-unwind-tables -fno-unwind-tables

override TRACE_ELF := build/example-trace.elf
QEMU_MACHINE := -machine virt -bios none -S -display none -serial none -nic none
QEMU_TRACE := $(QEMU_MACHINE) -kernel $(TRACE_ELF) -gdb stdio -monitor none

# GDBはstdioでQEMUへ接続する．POSIXではシェルをexecでQEMUに置き換える．
ifeq ($(OS),Windows_NT)
GDB_CONNECT = "target remote | \"$(RISCV_QEMU)\" $(QEMU_TRACE)"
else
GDB_CONNECT = $(call sh_quote,target remote | exec $(call sh_quote,$(RISCV_QEMU)) $(QEMU_TRACE))
endif

override ARTIFACTS := build/example.s build/example.o build/example.dump \
             build/task.s build/task.o build/task.dump
.SECONDARY: $(ARTIFACTS)
.PHONY: help check check-toolchain check-qemu all example task trace-example clean

help:
	@echo make check   - Check the toolchain and QEMU.
	@echo make example - Generate example.s, example.o and example.dump.
	@echo make task    - Generate task.s, task.o and task.dump.
	@echo make trace-example - Step through calc in QEMU with GDB.
	@echo make all     - Generate both examples and tasks.
	@echo make clean   - Remove generated assembly, objects, dumps and the trace ELF.

check: check-toolchain check-qemu

check-toolchain:
ifeq ($(RISCV_BIN),)
	$(info RISC-V toolchain was not found.)
	$(info Place the extracted folder at: $(STANDARD_PARENT)/$(PACKAGE))
	$(info Expected executable: $(STANDARD_PARENT)/$(PACKAGE)/bin/riscv-none-elf-gcc$(EXE))
	$(info The same bin directory must also contain riscv-none-elf-objdump$(EXE) and riscv-none-elf-gdb$(EXE).)
	$(info Do not extract the toolchain inside the compsys-ex01 repository.)
	@$(FAIL)
else
	$(info Toolchain source: $(TOOLCHAIN_SOURCE))
	$(info Toolchain directory: $(RISCV_TOOLCHAIN_ROOT))
	$(info GCC: $(RISCV_GCC))
	$(info objdump: $(RISCV_OBJDUMP))
	$(info GDB: $(RISCV_GDB))
	$(info Required package: xPack GNU RISC-V Embedded GCC 15.2.0-1)
	$(info ISA: RV32I / ABI: ILP32 / optimization: -O1)
ifeq ($(OS),Windows_NT)
	@("$(RISCV_GCC)" --version) | findstr /L /C:"xPack GNU RISC-V Embedded GCC" | findstr /R /C:" 15\.2\.0$$" || (echo ERROR: GCC 15.2.0 from the required xPack package was not found. See README.md. & exit /b 1)
	@("$(RISCV_OBJDUMP)" --version) | findstr /L /C:"xPack GNU RISC-V Embedded GCC" | findstr /R /C:" 2\.45$$" || (echo ERROR: objdump 2.45 from the required xPack package was not found. See README.md. & exit /b 1)
	@("$(RISCV_GDB)" --version) | findstr /L /C:"GNU gdb (xPack GNU RISC-V Embedded GCC" || (echo ERROR: xPack GDB was not found. See README.md. & exit /b 1)
else
	@"$(RISCV_GCC)" --version | grep -F 'xPack GNU RISC-V Embedded GCC' | grep -E ' 15\.2\.0$$' || { echo 'ERROR: GCC 15.2.0 from the required xPack package was not found. See README.md.'; exit 1; }
	@"$(RISCV_OBJDUMP)" --version | grep -F 'xPack GNU RISC-V Embedded GCC' | grep -E ' 2\.45$$' || { echo 'ERROR: objdump 2.45 from the required xPack package was not found. See README.md.'; exit 1; }
	@"$(RISCV_GDB)" --version | grep -F 'GNU gdb (xPack GNU RISC-V Embedded GCC' || { echo 'ERROR: xPack GDB was not found. See README.md.'; exit 1; }
endif
	@$(PROBE_C) | "$(RISCV_GCC)" $(TARGET_FLAGS) -x c -c - -o "$(NULL_DEVICE)" || (echo Minimal RV32I/ILP32 compile: FAILED. && $(FAIL))
	@echo Minimal RV32I/ILP32 compile: OK.
endif

check-qemu:
ifeq ($(QEMU_BIN),)
	$(info QEMU for RISC-V was not found.)
	$(info Place the extracted folder at: $(STANDARD_PARENT)/$(QEMU_PACKAGE))
	$(info Expected executable: $(STANDARD_PARENT)/$(QEMU_PACKAGE)/bin/$(QEMU_PROGRAM)$(EXE))
	$(info See the QEMU installation instructions in README.md.)
	@$(FAIL)
else
	$(info QEMU source: $(QEMU_SOURCE))
	$(info QEMU: $(RISCV_QEMU))
ifeq ($(OS),Windows_NT)
	@("$(RISCV_QEMU)" --version) | findstr /R /C:"^xPack QEMU emulator version 9\.2\.4$$" || (echo ERROR: xPack QEMU 9.2.4 is required. See README.md. & exit /b 1)
# virtのSiFive test finisher（0x100000）へPASS（0x5555）を書き込み，標準入力を使わず終了する．
	@"$(RISCV_QEMU)" $(QEMU_MACHINE) -monitor none -device loader,addr=0x100000,data=0x5555,data-len=4
else
	@"$(RISCV_QEMU)" --version | grep -E '^xPack QEMU emulator version 9\.2\.4$$' || { echo 'ERROR: xPack QEMU 9.2.4 is required. See README.md.'; exit 1; }
	@echo quit | "$(RISCV_QEMU)" $(QEMU_MACHINE) -monitor stdio > "$(NULL_DEVICE)" || (echo Paused QEMU virt startup: FAILED. && $(FAIL))
endif
	@echo Paused QEMU virt startup: OK.
endif

all: example task

example: build/example.s build/example.o build/example.dump
	@echo Ready: build/example.s build/example.o build/example.dump

task: build/task.s build/task.o build/task.dump
	@echo Ready: build/task.s build/task.o build/task.dump

build:
ifeq ($(OS),Windows_NT)
	@if not exist "build" mkdir "build"
else
	@mkdir -p "build"
endif

# ツールチェーンを検査してから，変更のあった生成物を作る．
build/%.s: src/%.c Makefile | check-toolchain build
	"$(RISCV_GCC)" $(COURSE_CFLAGS) -S "$<" -o "$@"

# 表示用.sと同じアセンブリをアセンブルする．リンクや実行はしない．
build/%.o: build/%.s Makefile | check-toolchain
	"$(RISCV_GCC)" $(TARGET_FLAGS) -c "$<" -o "$@"

build/%.dump: build/%.o Makefile | check-toolchain
	"$(RISCV_OBJDUMP)" -d "$<" > "$@"

$(TRACE_ELF): tools/trace_start.S src/example.c tools/trace.ld Makefile | check-toolchain build
	"$(RISCV_GCC)" -march=rv32i -mabi=ilp32 -O1 -g -ffreestanding -nostdlib -T tools/trace.ld tools/trace_start.S src/example.c -o "$@"

# 単一の仮想CPUの終了には，QEMU終了後の応答確認を要しないGDBのkパケットを使う．
# 正常時はGDBファイルのquit 0で終了する．途中エラーなら後続のkillとquit 1でQEMUを閉じ，失敗を返す．
trace-example: $(TRACE_ELF) tools/trace-example.gdb | check-qemu
	@"$(RISCV_GDB)" -nx -q --batch "$(TRACE_ELF)" -ex "set confirm off" -ex "set remote multiprocess-feature-packet off" -ex "set remote kill-packet off" \
	  -ex $(GDB_CONNECT) -x tools/trace-example.gdb -ex kill -ex "quit 1"

clean:
ifeq ($(OS),Windows_NT)
	@if exist "build\example.s" del /q "build\example.s"
	@if exist "build\example.o" del /q "build\example.o"
	@if exist "build\example.dump" del /q "build\example.dump"
	@if exist "build\task.s" del /q "build\task.s"
	@if exist "build\task.o" del /q "build\task.o"
	@if exist "build\task.dump" del /q "build\task.dump"
	@if exist "build\example-trace.elf" del /q "build\example-trace.elf"
else
	rm -f $(ARTIFACTS) "$(TRACE_ELF)"
endif
	@echo Clean complete.
