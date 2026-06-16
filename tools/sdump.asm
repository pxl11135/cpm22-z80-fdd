;===========================================================
;  SDUMP.COM
;  CP/M 2.2 raw sector dump utility
;
;  - BIOS を直接呼んで 1セクタ(128 byte) をダンプ
;  - 表示: offset  hex(16byte)  ASCII
;  - 物理セクタ番号指定
;===========================================================

        ORG     100H

BDOS        EQU     0005H

;----- BDOS function -----
F_CONOUT    EQU     2
F_PRINT     EQU     9
F_BUFIN     EQU     10
F_CURDRV    EQU     25

;----- BIOS jump offsets from BIOS base -----
OF_BOOT     EQU     0
OF_WBOOT    EQU     3
OF_CONST    EQU     6
OF_CONIN    EQU     9
OF_CONOUT   EQU     12
OF_LIST     EQU     15
OF_PUNCH    EQU     18
OF_READER   EQU     21
OF_HOME     EQU     24
OF_SELDSK   EQU     27
OF_SETTRK   EQU     30
OF_SETSEC   EQU     33
OF_SETDMA   EQU     36
OF_READ     EQU     39
OF_WRITE    EQU     42
OF_LISTST   EQU     45
OF_SECTRAN  EQU     48

MAXSEC      EQU     26

;===========================================================
;  start
;===========================================================
START:
        LD      SP,STACKTOP

        CALL    INIT_BIOS_ADDR
        CALL    GET_CURRENT_DRIVE

        LD      HL,MSG_TITLE
        CALL    PSTR

MAINPOS:
        CALL    ASK_DRIVE
        CALL    ASK_TRACK
        CALL    ASK_SECTOR

DODUMP:
        CALL    RAW_READ_SECTOR
        JR      NC,DUMP_OK

        LD      HL,MSG_READERR
        CALL    PSTR
        JP      CMD_LOOP

DUMP_OK:
        CALL    SHOW_HEADER
        CALL    DUMP_BUFFER

CMD_LOOP:
        LD      HL,MSG_CMD
        CALL    PSTR
        CALL    GETCHAR_UPPER
        CP      'Q'
        JP      Z,EXIT
        CP      'N'
        JP      Z,CMD_NEXT
        CP      'P'
        JP      Z,CMD_PREV
        CP      'T'
        JP      Z,MAINPOS

        JP      CMD_LOOP

CMD_NEXT:
        LD      A,(CURSEC)
        INC     A
        CP      MAXSEC+1
        JR      C,NX1
        LD      A,1
        LD      (CURSEC),A
        LD      A,(CURTRK)
        INC     A
        LD      (CURTRK),A
        JP      DODUMP
NX1:
        LD      (CURSEC),A
        JP      DODUMP

CMD_PREV:
        LD      A,(CURSEC)
        DEC     A
        JR      NZ,PV1
        LD      A,MAXSEC
        LD      (CURSEC),A
        LD      A,(CURTRK)
        OR      A
        JP      Z,DODUMP
        DEC     A
        LD      (CURTRK),A
        JP      DODUMP
PV1:
        LD      (CURSEC),A
        JP      DODUMP

EXIT:
        RET

;===========================================================
;  BIOS address initialization
;  0000: JP WBOOT
;  BIOS base = (address stored at 0001/0002) - 3
;===========================================================
INIT_BIOS_ADDR:
        LD      HL,(0001H)           ; WBOOT address
        DEC     HL
        DEC     HL
        DEC     HL
        LD      (BIOSBASE),HL

        ; SELDSK
        LD      HL,(BIOSBASE)
        LD      DE,OF_SELDSK
        ADD     HL,DE
        LD      (BIOS_SELDSK),HL

        ; SETTRK
        LD      HL,(BIOSBASE)
        LD      DE,OF_SETTRK
        ADD     HL,DE
        LD      (BIOS_SETTRK),HL

        ; SETSEC
        LD      HL,(BIOSBASE)
        LD      DE,OF_SETSEC
        ADD     HL,DE
        LD      (BIOS_SETSEC),HL

        ; SETDMA
        LD      HL,(BIOSBASE)
        LD      DE,OF_SETDMA
        ADD     HL,DE
        LD      (BIOS_SETDMA),HL

        ; READ
        LD      HL,(BIOSBASE)
        LD      DE,OF_READ
        ADD     HL,DE
        LD      (BIOS_READ),HL

        RET

;===========================================================
;  current drive
;===========================================================
GET_CURRENT_DRIVE:
        LD      C,F_CURDRV
        CALL    BDOS
        LD      (CURDRV),A
        RET

;===========================================================
;  ask drive
;===========================================================
ASK_DRIVE:
        LD      HL,MSG_DRIVE
        CALL    PSTR
        LD      A,(CURDRV)
        ADD     A,'A'
        CALL    COUT
        LD      HL,MSG_DRIVE2
        CALL    PSTR

        CALL    GETLINE
        LD      A,(INBUF+1)
        OR      A
        JR      Z,ADRV_DONE

        LD      A,(INBUF+2)
        CALL    TOUPPER
        SUB     'A'
        JR      C,ASK_DRIVE
        CP      16
        JR      NC,ASK_DRIVE
        LD      (CURDRV),A

ADRV_DONE:
        RET

;===========================================================
;  ask track
;===========================================================
ASK_TRACK:
ATRK1:
        LD      HL,MSG_TRACK
        CALL    PSTR
        CALL    GETLINE
        LD      A,(INBUF+1)
        OR      A
        JR      Z,ATRK1
        LD      HL,INBUF+2
        CALL    PARSE_DEC
        JR      C,ATRK1
        LD      (CURTRK),A
        RET

;===========================================================
;  ask sector (physical sector number)
;===========================================================
ASK_SECTOR:
ASEC1:
        LD      HL,MSG_SECTOR
        CALL    PSTR
        CALL    GETLINE
        LD      A,(INBUF+1)
        OR      A
        JR      Z,ASEC1
        LD      HL,INBUF+2
        CALL    PARSE_DEC
        JR      C,ASEC1
        OR      A
        JR      Z,ASEC1
        CP      MAXSEC+1
        JR      NC,ASEC1
        LD      (CURSEC),A
        RET

;===========================================================
;  raw read one sector via BIOS
;  in : CURDRV, CURTRK, CURSEC
;  out: CY=0 success, CY=1 error
;===========================================================
RAW_READ_SECTOR:
        ; SELDSK(C=drive)
        LD      A,(CURDRV)
        LD      C,A
        LD      HL,(BIOS_SELDSK)
        CALL    CALLHL
        ; HL = DPH (0 if invalid) だがここでは未チェック

        ; SETTRK(BC=track)
        LD      A,(CURTRK)
        LD      C,A
        LD      B,0
        LD      HL,(BIOS_SETTRK)
        CALL    CALLHL

        ; SETSEC(BC=sector)
        LD      A,(CURSEC)
        LD      C,A
        LD      B,0
        LD      HL,(BIOS_SETSEC)
        CALL    CALLHL

        ; SETDMA(BC=buffer)
        LD      BC,SECBUF
        LD      HL,(BIOS_SETDMA)
        CALL    CALLHL

        ; READ()
        LD      HL,(BIOS_READ)
        CALL    CALLHL
        OR      A
        JR      Z,RR_OK
        SCF
        RET
RR_OK:
        OR      A               ; carry clear
        RET

;===========================================================
;  show header
;===========================================================
SHOW_HEADER:
        CALL    CRLF
        LD      HL,MSG_HEAD1
        CALL    PSTR

        LD      A,(CURDRV)
        ADD     A,'A'
        CALL    COUT

        LD      HL,MSG_HEAD2
        CALL    PSTR
        LD      A,(CURTRK)
        CALL    PDEC

        LD      HL,MSG_HEAD3
        CALL    PSTR
        LD      A,(CURSEC)
        CALL    PDEC

        CALL    CRLF
        LD      HL,MSG_HEAD4
        CALL    PSTR
        CALL    CRLF
        RET

;===========================================================
;  dump sector buffer (128 bytes)
;===========================================================
DUMP_BUFFER:
        LD      HL,SECBUF
        XOR     A
        LD      (OFFSET),A
        LD      B,8              ; 8 lines x 16 bytes = 128

DLINE:
        ; offset
        LD      A,0
        CALL    PHEX8
        LD      A,(OFFSET)
        CALL    PHEX8
        LD      A,':'
        CALL    COUT
        LD      A,' '
        CALL    COUT

        PUSH    HL
        LD      C,16
DHEX:
        LD      A,(HL)
        CALL    PHEX8
        LD      A,' '
        CALL    COUT
        INC     HL
        DEC     C
        JR      NZ,DHEX

        LD      A,' '
        CALL    COUT
        LD      A,'|'
        CALL    COUT

        POP     HL
        LD      C,16
DASC:
        LD      A,(HL)
        CP      20H
        JR      C,DASC_DOT
        CP      7FH
        JR      NC,DASC_DOT
        JR      DASC_OUT
DASC_DOT:
        LD      A,'.'
DASC_OUT:
        CALL    COUT
        INC     HL
        DEC     C
        JR      NZ,DASC

        LD      A,'|'
        CALL    COUT
        CALL    CRLF

        LD      A,(OFFSET)
        ADD     A,16
        LD      (OFFSET),A

        DJNZ    DLINE
        RET

;===========================================================
;  GETLINE  (BDOS buffered input)
;===========================================================
GETLINE:
        LD      DE,INBUF
        LD      C,F_BUFIN
        CALL    BDOS

        ; null terminate
        LD      A,(INBUF+1)
        LD      E,A
        LD      D,0
        LD      HL,INBUF+2
        ADD     HL,DE
        LD      (HL),0
        RET

;===========================================================
;  GETCHAR_UPPER
;===========================================================
GETCHAR_UPPER:
        CALL    GETCHAR
        CALL    TOUPPER
        RET

GETCHAR:
        LD      C,1
        CALL    BDOS
        RET

;===========================================================
;  PARSE_DEC
;  HL -> zero terminated string
;  out: A=value, CY=0 success / CY=1 error
;===========================================================
PARSE_DEC:
        LD      A,(HL)
        OR      A
        JR      Z,PDEC_ERR         ; empty

        LD      D,0                ; result in D

PDEC_LP:
        LD      A,(HL)
        OR      A
        JR      Z,PDEC_OK

        CP      '0'
        JR      C,PDEC_ERR
        CP      '9'+1
        JR      NC,PDEC_ERR
        SUB     '0'
        LD      B,A                ; digit in B

        ; A = D * 10 + B
        LD      A,D
        LD      E,A
        XOR     A
        LD      C,10
PDEC_M10:
        ADD     A,E
        DEC     C
        JR      NZ,PDEC_M10
        ADD     A,B
        LD      D,A

        INC     HL
        JR      PDEC_LP

PDEC_OK:
        LD      A,D
        OR      A               ; carry clear
        RET

PDEC_ERR:
        SCF
        RET

;===========================================================
;  print decimal A (0..255)
;===========================================================
PDEC:
        PUSH    AF
        PUSH    BC
        PUSH    DE

        LD      B,0             ; hundreds
        LD      C,0             ; tens
        LD      E,A

PD100:
        LD      A,E
        CP      100
        JR      C,PD10
        SUB     100
        LD      E,A
        INC     B
        JR      PD100

PD10:
        LD      A,E
        CP      10
        JR      C,PD1
        SUB     10
        LD      E,A
        INC     C
        JR      PD10

PD1:
        LD      A,B
        OR      A
        JR      Z,PD_SKIP100
        ADD     A,'0'
        CALL    COUT
PD_SKIP100:
        LD      A,C
        OR      A
        JR      Z,PD_SKIP10CHK
        ADD     A,'0'
        CALL    COUT
        JR      PD_LAST

PD_SKIP10CHK:
        LD      A,B
        OR      A
        JR      Z,PD_LAST
        LD      A,'0'
        CALL    COUT

PD_LAST:
        LD      A,E
        ADD     A,'0'
        CALL    COUT

        POP     DE
        POP     BC
        POP     AF
        RET

;===========================================================
;  print hex byte in A
;===========================================================
PHEX8:
        PUSH    AF
        RRCA
        RRCA
        RRCA
        RRCA
        AND     0FH
        CALL    PHEXN
        POP     AF
        AND     0FH
        CALL    PHEXN
        RET

PHEXN:
        ADD     A,'0'
        CP      '9'+1
        JR      C,PHX1
        ADD     A,7
PHX1:
        CALL    COUT
        RET

;===========================================================
;  print $ terminated string
;===========================================================
PSTR:
        PUSH    DE
        EX      DE,HL
        LD      C,F_PRINT
        CALL    BDOS
        POP     DE
        RET

;===========================================================
;  COUT / CRLF / TOUPPER
;===========================================================
COUT:
        PUSH    BC
        PUSH    DE
        PUSH    HL
        LD      E,A
        LD      C,F_CONOUT
        CALL    BDOS
        POP     HL
        POP     DE
        POP     BC
        RET

CRLF:
        LD      A,0DH
        CALL    COUT
        LD      A,0AH
        CALL    COUT
        RET

TOUPPER:
        CP      'a'
        RET     C
        CP      'z'+1
        RET     NC
        SUB     20H
        RET

;===========================================================
;  indirect call to HL
;===========================================================
CALLHL:
        JP      (HL)

;===========================================================
;  data
;===========================================================
MSG_TITLE:
        DB 0DH,0AH
        DB 'SDUMP  Raw Sector Dump Utility',0DH,0AH
        DB 'physical sector number input / 128 bytes dump',0DH,0AH,'$'

MSG_DRIVE:
        DB 0DH,0AH,'Drive [A-P]  (Enter=current ', '$'
MSG_DRIVE2:
        DB '): $'

MSG_TRACK:
        DB 'Track  : $'

MSG_SECTOR:
        DB 'Sector : $'

MSG_READERR:
        DB 0DH,0AH,'*** READ ERROR ***',0DH,0AH,'$'

MSG_HEAD1:
        DB 'Drive $'
MSG_HEAD2:
        DB '  Track $'
MSG_HEAD3:
        DB '  Sector $'
MSG_HEAD4:
        DB 'Offset  +0 +1 +2 +3 +4 +5 +6 +7 +8 +9 +A +B +C +D +E +F   ASCII', '$'

MSG_CMD:
        DB 0DH,0AH,'[N]ext  [P]rev  [T]rack/Sector  [Q]uit ? $'

;----- work -----
BIOSBASE:       DW  0
BIOS_SELDSK:    DW  0
BIOS_SETTRK:    DW  0
BIOS_SETSEC:    DW  0
BIOS_SETDMA:    DW  0
BIOS_READ:      DW  0

CURDRV:         DB  0
CURTRK:         DB  0
CURSEC:         DB  1
OFFSET:         DB  0

; BDOS buffered input area
; [0]=max, [1]=count, [2..]=data
INBUF:
        DB  31
        DB  0
        DS  32

SECBUF:
        DS  128

STACK:
        DS  64
STACKTOP:

        END