; Native CP/M 2.2 BIOS for the Z80 Retro Computer.
; 16 KiB volatile RAM disk, 32 sectors per track, 128 bytes per sector.

        ORG 09A00h

CCP:            EQU 08400h
BDOS:           EQU 08C00h
SYSTEM_COPY:    EQU 0A000h
SYSTEM_SIZE:    EQU 01600h
BIOS_STACK:     EQU 0BFFFh
DISK_BASE:      EQU 0C000h
UART_DATA:      EQU 00h
UART_LSR:       EQU 05h
CONTROL_PORT:   EQU 10h
LCD_PORT:       EQU 18h
LCD_DELAY_COUNT: EQU 64       ; About 208 us at 8 MHz

        JP BOOT
        JP WBOOT
        JP CONST
        JP CONIN
        JP CONOUT
        JP LIST
        JP PUNCH
        JP READER
        JP HOME
        JP SELDSK
        JP SETTRK
        JP SETSEC
        JP SETDMA
        JP READ
        JP WRITE
        JP LISTST
        JP SECTRAN

BOOT:
        DI
        LD SP,BIOS_STACK

        ; Save pristine CCP and BDOS for warm starts.
        LD HL,CCP
        LD DE,SYSTEM_COPY
        LD BC,SYSTEM_SIZE
        LDIR

        ; The RAM-loaded image already contains the initial disk contents.

        XOR A
        LD (0003h),A
        LD (0004h),A

        LD HL,BANNER
BOOT_PRINT:
        LD A,(HL)
        OR A
        JR Z,START_CPM
        LD C,A
        CALL CONOUT
        INC HL
        JR BOOT_PRINT

WBOOT:
        DI
        LD SP,BIOS_STACK
        LD HL,SYSTEM_COPY
        LD DE,CCP
        LD BC,SYSTEM_SIZE
        LDIR

START_CPM:
        CALL LCD_BANNER

        LD A,0C3h
        LD (0000h),A
        LD HL,09A03h
        LD (0001h),HL
        LD (0005h),A
        LD HL,BDOS+6
        LD (0006h),HL

        LD BC,0080h
        CALL SETDMA
        LD A,(0004h)
        AND 0F0h             ; Preserve user number, select drive A
        LD (0004h),A
        LD C,A
        JP CCP+3

; The monitor has already initialized the LCD. Replace line 2 only.
; Q0 must stay high to keep all 64 KiB of SRAM mapped.
LCD_BANNER:
        LD A,01h              ; RAM_ONLY, RS = 0 (command)
        OUT (CONTROL_PORT),A
        LD A,0C0h             ; Start of the second display line
        CALL LCD_WRITE

        LD A,03h              ; RAM_ONLY, RS = 1 (data)
        OUT (CONTROL_PORT),A
        LD HL,LCD_VERSION_TEXT

LCD_BANNER_NEXT:
        LD A,(HL)
        OR A
        JR Z,LCD_BANNER_DONE
        CALL LCD_WRITE
        INC HL
        JR LCD_BANNER_NEXT

LCD_BANNER_DONE:
        LD A,01h              ; Restore command mode with RAM_ONLY active
        OUT (CONTROL_PORT),A
        RET

LCD_WRITE:
        OUT (LCD_PORT),A
        LD BC,LCD_DELAY_COUNT
LCD_WAIT:
        DEC BC
        LD A,B
        OR C
        JR NZ,LCD_WAIT
        RET

CONST:
        IN A,(UART_LSR)
        AND 01h
        RET Z
        LD A,0FFh
        RET

CONIN:
        CALL CONST
        JR Z,CONIN
        IN A,(UART_DATA)
        AND 07Fh
        RET

CONOUT:
        IN A,(UART_LSR)
        BIT 5,A
        JR Z,CONOUT
        LD A,C
        OUT (UART_DATA),A
        RET

; Optional devices use silent output and end-of-file input.
LIST:
PUNCH:
        RET
READER:
        LD A,01Ah
        RET
LISTST:
        XOR A
        RET

HOME:
        LD BC,0
SETTRK:
        LD (TRACK),BC
        RET

SELDSK:
        LD HL,0
        LD A,C
        OR A
        RET NZ
        LD HL,DPH
        RET

SETSEC:
        LD (SECTOR),BC
        RET

SETDMA:
        LD (DMA),BC
        RET

SECTRAN:
        LD H,B
        LD L,C
        RET

; Return HL = RAM disk sector base and carry clear, or carry set on error.
DISK_ADDRESS:
        LD HL,(TRACK)
        LD A,H
        OR A
        JR NZ,DISK_ERROR
        LD A,L
        CP 4
        JR NC,DISK_ERROR
        ADD A,A
        ADD A,A
        ADD A,A
        ADD A,A
        ADD A,0C0h
        LD D,A
        LD E,0

        LD HL,(SECTOR)
        LD A,H
        OR A
        JR NZ,DISK_ERROR
        LD A,L
        CP 32
        JR NC,DISK_ERROR
        ; Multiply the sector number by 128.
        LD H,0
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,DE
        OR A
        RET
DISK_ERROR:
        SCF
        RET

READ:
        PUSH BC
        PUSH DE
        PUSH HL
        CALL DISK_ADDRESS
        JR C,IO_ERROR
        LD DE,(DMA)
        JR DISK_COPY

WRITE:
        PUSH BC
        PUSH DE
        PUSH HL
        CALL DISK_ADDRESS
        JR C,IO_ERROR
        EX DE,HL
        LD HL,(DMA)

DISK_COPY:
        LD BC,128
        LDIR
        XOR A
        JR IO_DONE
IO_ERROR:
        LD A,1
IO_DONE:
        POP HL
        POP DE
        POP BC
        RET

TRACK:          DW 0
SECTOR:         DW 0
DMA:            DW 0080h

DPH:
        DW 0,0,0,0
        DW DIRBUF,DPB,0,ALV

DPB:
        DW 32                ; SPT
        DB 3,7,0             ; BSH, BLM, EXM
        DW 15,31             ; DSM, DRM
        DB 080h,0            ; AL0, AL1 (one directory block)
        DW 0,0               ; CKS, OFF

DIRBUF:         DEFS 128,0
ALV:            DEFS 2,0

BANNER:
        DB 0Dh,0Ah,"Z80 CP/M 2.2 - 16K RAM disk",0Dh,0Ah,0

LCD_VERSION_TEXT:
        DB "CP/M 2.2        ",00h
