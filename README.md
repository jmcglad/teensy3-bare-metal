# Teensy 3.0 Bare Metal Example

An example project showing how to blink the LED on the Teensy 3.0 board using plain C code.

## Building and Usage

Make sure you have the [gcc-arm-none-eabi](https://packages.debian.org/search?keywords=gcc-arm-none-eabi&searchon=names&suite=stable&section=main) toolchain installed and it's available on your PATH.

1. Run `make` to build the application and generate a hex file.
2. Use the Teensy loader program which comes with [Teensyduino](https://www.pjrc.com/teensy/td_download.html) to flash the hex file to the Teensy.
3. Reboot the Teensy.

## How This Code Works

### The Systick

In `blink.c`, we start with the following:

```c
volatile uint32_t systick_millis_count = 0;


static inline uint32_t millis()
{
    volatile uint32_t ret = systick_millis_count;
    return ret;
}
```

Notice how `systick_millis_count` is declared volatile. This is because the value of `systick_millis_count` is modified by the interrupt service routine (ISR) invoked by the systick interrupt of the microcontroller. Therefore, we need to tell the compiler this variable is modified outside of the visible code and it shouldn't try to optimize the variable away.

The ISR which actually handles the interrupt and increments `systick_millis_count` is located in `mk20dx128.c`:

```c
extern volatile uint32_t systick_millis_count;

...

void systick_default_isr(void)
{
    ++systick_millis_count;
}

...

void systick_isr(void)        __attribute__ ((weak, alias("systick_default_isr")));
```

### The Interrupt Vectors

We now know where the function is defined which executes upon a systick interrupt. But how does the microcontroller know where to find this function? That's accomplished by using a vector table.

```c
__attribute__ ((section(".vectors"), used))
void (* const _isr_functions[])(void) = {
    (void *)&_estack,      /**< 0 ARM: Initial stack pointer */
    reset_isr,             /**< 1 ARM: Initial program counter */
    nmi_isr,               /**< 2 ARM: Non-Maskable Interrupt (NMI) */
    hardfault_isr,         /**< 3 ARM: Hard fault */
    memmanagement_isr,     /**< 4 ARM: Mem management fault */
    busfault_isr,          /**< 5 ARM: Bus fault */
    usagefault_isr,        /**< 6 ARM: Usage fault */
    fault_isr,             /**< 7 -- */
    fault_isr,             /**< 8 -- */
    fault_isr,             /**< 9 -- */
    fault_isr,             /**< 10 -- */
    svc_isr,               /**< 11 ARM: Supervisor call */
    debugmon_isr,          /**< 12 ARM: Debug monitor */
    fault_isr,             /**< 13 -- */
    pendsv_isr,            /**< 14 ARM: Pendable service request */
    systick_isr            /**< 15 ARM: System tick timer */
};
```

The table above does not contain all the possible interrupts which the MK20DX128 can fire. It only contains those we need to blink the LED. The [ARM CMSIS](https://www.keil.arm.com/cmsis) defines these first 16 standard vectors. Note, the reason they're called vectors is because each one points to a function. The functions all return void and take no arguments.

A special thing to note about the table above is the values of the first and second elements of the array. The first element, the address of `_estack`, sets the initial value of the stack pointer (SP register) on the ARM processor. The stack pointer is initially set to the end of the stack because the stack grows from end to start. Its value is defined in the linker script, `mk20dx128.ld`. The second element, `reset_isr`, sets the initial value of the program counter (PC register) on the ARM processor. The initial program counter is set to the location of our reset handler function.

Don't worry about the content of the `reset_isr` function for the time being. I borrowed most of its implementation from the code that comes with Teensyduino.

### The `main` and `delay` Functions

`main` is called towards the end of the reset handler. `main` is where you put the start of your application logic. A common practice is dividing `main` into a setup code section and a main/forever/super loop section. `main` should never return. It should continue to execute its main loop as long as the microcontroller has power.

The `delay` function is a simple blocking delay which returns once a certain number of milliseconds have elapsed.

The LED is controlled from `main` by manipulating the values of the peripheral registers which control the state of the GPIO pin the LED is connected to. On the Teensy board, the LED is connected to pin 13. Note, the following information about the registers can be found in the [Kinetis K20 reference manual](https://www.pjrc.com/teensy/K20P64M50SF0RM.pdf). The register macros (e.g., `PORTC_PCR5`) come from the Teensy 3.0 header file `mk20dx128.h`.

The first step in determining which registers to use is to locate where pin 13 on the Teensy board is connected to on the K20 microcontroller. Pin 13 on the Teensy board is port C pin 5 on the microcontroller. Looking at the PORT section of the documentation, each port and pin combo has a control register associated with it. It also says that a pin can be put into GPIO mode by setting just bit 8 to 1.

```c
PORTC_PCR5 = (uint32_t)(1 << 8);
```

The pin is in the right mode of operation now. Next, we need to set the direction data will flow on this pin. In the GPIO section of the documentation, we see there is a register just for this purpose. For this register, a value of 0 on a bit means the corresponding numbered pin is set for input, whereas a value of 1 means output. We want to set port C pin 5 to output, so we do the following:

```c
GPIOC_PDDR |= (uint32_t)(1 << 5);
```

Next, we need to explicitly allow the bits to be set in the data output register for our port and pin. This is accomplished by setting the corresponding numbered bit to 1 in the set output register (PSOR).

```c
GPIOC_PSOR |= (uint32_t)(1 << 5);
```

The correct port and pin combo is now set for output. In the main loop, we use a special toggle register (PTOR) to finally manipulate the output state on our LED's pin. We could have instead used an XOR operation to toggle the state of the pin on the pin data output register (PDOR) but since the pin toggle output register is a builtin feature of our microcontroller, it is more elegant to use it.

```c
GPIOC_PTOR |= (uint32_t)(1 << 5);
```

The LED should now be blinking at the rate specified by the delay function call.
