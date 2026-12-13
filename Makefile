NASM ?= nasm
LLD_LINK ?= lld-link
QEMU ?= qemu-system-x86_64

OVMF_CODE ?= /usr/share/edk2/x64/OVMF_CODE.4m.fd
OVMF_VARS ?= /usr/share/edk2/x64/OVMF_VARS.4m.fd
BUILD_DIR := build
ESP_DIR := $(BUILD_DIR)/esp
EFI_APP := $(ESP_DIR)/EFI/BOOT/BOOTX64.EFI
OBJECT := $(BUILD_DIR)/spec.obj
VARS_FILE := $(BUILD_DIR)/OVMF_VARS.4m.fd

.PHONY: all run clean

all: $(EFI_APP)

$(OBJECT): src/boot.asm
	mkdir -p $(BUILD_DIR)
	$(NASM) -f win64 $< -o $@

$(EFI_APP): $(OBJECT)
	mkdir -p $(dir $@)
	$(LLD_LINK) /subsystem:efi_application /entry:efi_main /nodefaultlib /machine:x64 /out:$@ $<

$(VARS_FILE): $(OVMF_VARS)
	mkdir -p $(BUILD_DIR)
	cp $(OVMF_VARS) $@

run: $(EFI_APP) $(VARS_FILE)
	$(QEMU) -machine q35 -m 256M \
		-drive if=pflash,format=raw,readonly=on,file=$(OVMF_CODE) \
		-drive if=pflash,format=raw,file=$(VARS_FILE) \
		-drive format=raw,file=fat:rw:$(abspath $(ESP_DIR)) -net none

clean:
	rm -rf $(BUILD_DIR)
