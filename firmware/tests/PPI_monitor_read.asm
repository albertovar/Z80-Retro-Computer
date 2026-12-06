; 82C55A Mode 0 input test. Standalone EEPROM program at 0000h.
; Configures all 24 PPI lines as inputs and displays one byte per
; port in A, B, C order as six hexadecimal digits on LCD line 2.
; Refreshes the digit positions about every 100 ms at 8 MHz.
; A blinking dot in the last column of line 1 marks each refresh.

        ORG 0000h

CONTROL:          EQU 10h
LCD_PORT:         EQU 18h
PPI_PORT_A:       EQU 08h
PPI_CONTROL:      EQU 0Bh
PPI_MODE0_INPUT:  EQU 9Bh

; LCD delays use a 26 T-state loop (21 T-states on the last iteration).
; Timing assumes the current PCB CPU clock of 8 MHz.
LCD_POWER_DELAY:  EQU 16000   ; 52 ms
LCD_FIRST_DELAY:  EQU 2000    ; 6.5 ms
LCD_SHORT_DELAY:  EQU 64      ; 208 us
LCD_CLEAR_DELAY:  EQU 800     ; 2.6 ms
PPI_POLL_DELAY:   EQU 30769   ; 100 ms at 8 MHz

START:
        DI
        LD SP,0FFFFh          ; SRAM in standard memory mode

        XOR A                 ; Q0 = 0 (ROM enabled), Q1 = 0 (LCD commands)
        OUT (CONTROL),A
        LD A,PPI_MODE0_INPUT  ; Mode 0, A/B and both halves of C as inputs
        OUT (PPI_CONTROL),A
        CALL LCD_INIT
        LD L,20h              ; Activity marker starts as a space

READ_PORTS:
        LD BC,PPI_PORT_A      ; Keep the upper I/O address fixed at 00h
        IN A,(C)              ; Port A, 08h
        LD D,A
        INC C
        IN A,(C)              ; Port B, 09h
        LD E,A
        INC C
        IN A,(C)              ; Port C, 0Ah
        LD H,A

        LD A,0CAh             ; Line 2, column 11, after "PPI test  "
        CALL LCD_WRITE
        LD A,02h              ; Q0 = 0 (ROM enabled), Q1 = 1 (LCD data)
        OUT (CONTROL),A

        LD A,D
        CALL LCD_HEX_BYTE
        LD A,E
        CALL LCD_HEX_BYTE
        LD A,H
        CALL LCD_HEX_BYTE

        XOR A
        OUT (CONTROL),A
        LD A,8Fh              ; Line 1, column 16
        CALL LCD_WRITE
        LD A,02h
        OUT (CONTROL),A
        LD A,L
        XOR 0Eh               ; Toggle between space (20h) and dot (2Eh)
        LD L,A
        CALL LCD_WRITE

        XOR A
        OUT (CONTROL),A       ; Restore command mode for the next update
        LD BC,PPI_POLL_DELAY
        CALL LCD_DELAY
        JR READ_PORTS

; Print A as two uppercase hexadecimal digits. Preserves DE and HL.
LCD_HEX_BYTE:
        PUSH AF
        RRCA
        RRCA
        RRCA
        RRCA
        CALL LCD_HEX_DIGIT
        POP AF

LCD_HEX_DIGIT:
        AND 0Fh
        CP 0Ah
        JR C,LCD_HEX_NUMBER
        ADD A,07h
LCD_HEX_NUMBER:
        ADD A,30h
        JP LCD_WRITE

LCD_INIT:
        LD BC,LCD_POWER_DELAY
        CALL LCD_DELAY

        ; Repeat the 8-bit Function Set sequence from LCD_monitor.asm.
        LD A,38h
        OUT (LCD_PORT),A
        LD BC,LCD_FIRST_DELAY
        CALL LCD_DELAY

        LD A,38h
        CALL LCD_WRITE
        LD A,38h
        CALL LCD_WRITE
        LD A,38h              ; 8-bit interface, two lines, 5x8 font
        CALL LCD_WRITE

        LD A,08h              ; Display off
        CALL LCD_WRITE

        LD A,01h              ; Clear display
        OUT (LCD_PORT),A
        LD BC,LCD_CLEAR_DELAY
        CALL LCD_DELAY

        LD A,06h              ; Increment cursor, no display shift
        CALL LCD_WRITE

        LD HL,LCD_TITLE       ; Clear display positioned the cursor on line 1
        CALL LCD_PRINT

        LD A,0C0h             ; DDRAM address for the start of line 2
        CALL LCD_WRITE
        LD HL,LCD_TEST_NAME
        CALL LCD_PRINT

        LD A,0Ch              ; Display on, cursor and blink off

LCD_WRITE:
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
        DB "PPI test  ",00h
