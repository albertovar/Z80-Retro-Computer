; 82C55A Mode 0 output test. Standalone EEPROM program at 0000h.
; Initializes the LCD with the mainboard banner and "PPI test output".
; Drives one output high at a time, starting at PC7 and sweeping
; through C, B and A to PA0. Reverses at each end and repeats.
; The 8 MHz CPU clock gives an LED hold time of about 100 ms.

        ORG 0000h

CONTROL:          EQU 10h
LCD_PORT:         EQU 18h
PPI_PORT_A:       EQU 08h
PPI_PORT_C:       EQU 0Ah
PPI_CONTROL:      EQU 0Bh
PPI_MODE0_OUTPUT: EQU 80h

; LCD delays use a 26 T-state loop (21 T-states on the last iteration).
; Timing assumes the current PCB CPU clock of 8 MHz.
LCD_POWER_DELAY:  EQU 16000   ; 52 ms
LCD_FIRST_DELAY:  EQU 2000    ; 6.5 ms
LCD_SHORT_DELAY:  EQU 64      ; 208 us
LCD_CLEAR_DELAY:  EQU 800     ; 2.6 ms
LED_STEP_DELAY:   EQU 30769   ; 100 ms at 8 MHz

START:
        DI
        LD SP,0FFFFh          ; SRAM in standard memory mode

        XOR A                 ; Q0 = 0 (ROM enabled), Q1 = 0 (LCD commands)
        OUT (CONTROL),A
        CALL LCD_INIT

        LD A,PPI_MODE0_OUTPUT ; Mode 0, A/B and both halves of C as outputs
        OUT (PPI_CONTROL),A
                              ; The mode write clears all output latches.
        LD BC,PPI_PORT_C
        LD D,80h              ; Start at PC7, the rightmost output

SWEEP_LEFT_LED:
        CALL SHOW_LED
        SRL D
        JR NZ,SWEEP_LEFT_LED

        LD A,C
        CP PPI_PORT_A
        JR Z,TURN_RIGHT

        XOR A
        OUT (C),A             ; Clear the old port before selecting the next
        DEC C
        LD D,80h
        JR SWEEP_LEFT_LED

TURN_RIGHT:
        LD D,02h              ; PA0 just lit, so resume at PA1

SWEEP_RIGHT_LED:
        CALL SHOW_LED
        SLA D
        JR NZ,SWEEP_RIGHT_LED

        LD A,C
        CP PPI_PORT_C
        JR Z,TURN_LEFT

        XOR A
        OUT (C),A
        INC C
        LD D,01h
        JR SWEEP_RIGHT_LED

TURN_LEFT:
        LD D,40h              ; PC7 just lit, so resume at PC6
        JR SWEEP_LEFT_LED

SHOW_LED:
        LD A,D
        OUT (C),A
        PUSH BC
        LD BC,LED_STEP_DELAY
        CALL LCD_DELAY
        POP BC
        RET

LCD_INIT:
        LD BC,LCD_POWER_DELAY
        CALL LCD_DELAY

        ; Repeat the 8-bit Function Set sequence from LCD_monitor.asm.
        LD A,38h
        OUT (LCD_PORT),A
        LD BC,LCD_FIRST_DELAY
        CALL LCD_DELAY

        LD A,38h
        CALL LCD_COMMAND
        LD A,38h
        CALL LCD_COMMAND
        LD A,38h              ; 8-bit interface, two lines, 5x8 font
        CALL LCD_COMMAND

        LD A,08h              ; Display off
        CALL LCD_COMMAND

        LD A,01h              ; Clear display
        OUT (LCD_PORT),A
        LD BC,LCD_CLEAR_DELAY
        CALL LCD_DELAY

        LD A,06h              ; Increment cursor, no display shift
        CALL LCD_COMMAND

        LD HL,LCD_TITLE       ; Clear display positioned the cursor on line 1
        CALL LCD_PRINT

        LD A,0C0h             ; DDRAM address for the start of line 2
        CALL LCD_COMMAND
        LD HL,LCD_TEST_NAME
        CALL LCD_PRINT

        LD A,0Ch              ; Display on, cursor and blink off

LCD_COMMAND:
        OUT (LCD_PORT),A
        LD BC,LCD_SHORT_DELAY

LCD_DELAY:
        DEC BC
        LD A,B
        OR C
        JR NZ,LCD_DELAY
        RET

; Print the zero-terminated string at HL and restore command mode.
LCD_PRINT:
        LD A,02h              ; Q0 = 0 (ROM enabled), Q1 = 1 (LCD data)
        OUT (CONTROL),A

LCD_PRINT_NEXT:
        LD A,(HL)
        OR A
        JR Z,LCD_PRINT_DONE
        OUT (LCD_PORT),A
        LD BC,LCD_SHORT_DELAY
        CALL LCD_DELAY
        INC HL
        JR LCD_PRINT_NEXT

LCD_PRINT_DONE:
        OUT (CONTROL),A       ; A = 00h, selecting LCD commands
        RET

LCD_TITLE:
        DB "-Z80 mainboard-",00h

LCD_TEST_NAME:
        DB "PPI test output",00h
