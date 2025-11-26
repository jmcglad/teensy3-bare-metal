TARGET = blink
ELF = $(TARGET).elf
HEX = $(TARGET).hex

LINKER_SCRIPT = mk20dx128.ld

# Preprocessor flags
CPPFLAGS = -DF_CPU=48000000 -D__MK20DX128__ -I. -MMD

# C compiler flags
CFLAGS = -std=gnu99 -Wall -g -Os -mcpu=cortex-m4 -mthumb -nostdlib -ffreestanding

# Linker flags
LDFLAGS = -Wl,--gc-sections -mcpu=cortex-m4 -mthumb -T$(LINKER_SCRIPT)

# Toolchain programs
PREFIX = arm-none-eabi-
CC = $(PREFIX)gcc
OBJCOPY = $(PREFIX)objcopy
SIZE = $(PREFIX)size

# Lists of the source, object, and dependency files
SRCS = blink.c mk20dx128.c
OBJS = $(SRCS:.c=.o)
DEPS = $(SRCS:.c=.d)

#
# Rules
#

.PHONY: all clean

all: $(HEX)

$(HEX): $(ELF)
	$(OBJCOPY) -O ihex -R .eeprom $< $@
	$(SIZE) $<

$(ELF): $(OBJS) $(LINKER_SCRIPT)
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ $(OBJS)

%.o: %.c
	$(CC) $(CPPFLAGS) $(CFLAGS) -c -o $@ $<

clean:
	$(RM) $(OBJS) $(DEPS) $(ELF) $(HEX)

# Compiler-generated dependency rules
# THIS MUST BE THE LAST LINE IN THE MAKEFILE
-include $(DEPS)
