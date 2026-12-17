; Original project: xmodem80 (XR.Z80)
; Original author: Mats Engstrom (SmallRoomLabs)
; Copyright (c) 2017 Mats Engstrom
; Modified by Jun Watanabe, 2026
;
; SPDX-License-Identifier: MIT
; https://github.com/mengstr/xmodem80
; See THIRD_PARTY_NOTICES.md for full license terms.
;

;*****************************************************************************
; XR - Xmodem Receive for Z80 CP/M 2.2
; Modified for:
;   console messages : normal CON:
;   xmodem transfer  : 8251 direct I/O
;   8251 DATA port   : 0FCH
;   8251 CTRL/STAT   : 0FDH
;   clock            : 2.4576MHz / 16 = 153.6kHz to RxC/TxC
;   mode             : async x16, 9600bps, 8N1
;*****************************************************************************

;
; Common entry points and locations
;
BOOT:     EQU 0000H
BDOS:     EQU 0005H
DFCB:     EQU 005CH
DFCBcr:   EQU DFCB+32

USARTD:   EQU 0FCH          ; 8251 data port
USARTC:   EQU 0FDH          ; 8251 status/control port

;
; BDOS function codes
;
CLOSEFIL: EQU 16
DELFILE:  EQU 19
WRTSEQ:   EQU 21
FCREATE:  EQU 22
PUTDMA:   EQU 26

;
; ASCII / control codes
;
LF:       EQU 0AH
CR:       EQU 0DH
SOH:      EQU 01H
EOT:      EQU 04H
ACK:      EQU 06H
NAK:      EQU 15H
CAN:      EQU 18H

;
; Start of code
;
        ORG 0100H

START:
; Patch BIOS jump page dynamically like original XR
        LD   A,(0002H)
        LD   (CONST+2),A
        LD   (CONIN+2),A
        LD   (CONOUT+2),A

        LD   (oldSP),SP
        LD   SP,stackend

        CALL SERINIT

        LD   HL,msgHeader
        CALL PrintString0

; Check that a filename was supplied
        LD   A,(DFCB+1)
        CP   ' '
        JP   Z,NoFileName

; Clear CR field before create
        XOR  A
        LD   (DFCBcr),A

; Create file
        LD   DE,DFCB
        LD   C,FCREATE
        CALL BDOS
        INC  A
        JP   Z,FailCreateFile

; Init expected packet number
        LD   A,01H
        LD   (pktNo),A
        LD   A,0FEH
        LD   (pktNo1c),A

GetNewPacket:
        LD   A,20
        LD   (retrycnt),A

NPloop:
; Wait for first byte of packet, timeout gives retry
        LD   A,05H
        CALL GetCharTmo
        JP   NC,NotPacketTimeout

        LD   HL,retrycnt
        DEC  (HL)
        JP   Z,Failure

        LD   C,NAK
        CALL SEROUTC
        JP   NPloop

NotPacketTimeout:
        CP   EOT
        JP   Z,Done
        CP   CAN
        JP   Z,Cancelled
        CP   SOH
        JP   NZ,NPloop

; Store SOH
        LD   HL,packet
        LD   (HL),A
        INC  HL
        PUSH HL

; Read remaining 131 bytes:
; pktno, ~pktno, 128 data, checksum
        LD   B,131
GetRestOfPacket:
        PUSH BC
        LD   A,01H
        CALL GetCharTmo
        POP  BC

        POP  HL
        LD   (HL),A
        INC  HL
        PUSH HL

        DJNZ GetRestOfPacket

; Remove final saved HL from stack
        POP  HL

; Check checksum over 128 data bytes
        LD   HL,packet+3
        LD   B,128
        XOR  A
ChkLoop:
        ADD  A,(HL)
        INC  HL
        DJNZ ChkLoop

; HL now points to checksum byte
        CP   (HL)
        JP   NZ,Failure

; Check packet number
        LD   A,(pktNo)
        LD   C,A
        LD   A,(packet+1)
        CP   C
        JP   NZ,Failure

; Check complement
        LD   A,(pktNo1c)
        LD   C,A
        LD   A,(packet+2)
        CP   C
        JP   NZ,Failure

; Write 128-byte data block to file
        LD   DE,packet+3
        LD   C,PUTDMA
        CALL BDOS

        LD   DE,DFCB
        LD   C,WRTSEQ
        CALL BDOS
        CP   00H
        JP   NZ,FailWrite

; Advance expected packet number
        LD   HL,pktNo
        INC  (HL)
        LD   HL,pktNo1c
        DEC  (HL)

; ACK good packet
        LD   C,ACK
        CALL SEROUTC
        JP   GetNewPacket


DeleteFile:
        LD   DE,DFCB
        LD   C,DELFILE
        JP   BDOS

CloseFile:
        LD   DE,DFCB
        LD   C,CLOSEFIL
        JP   BDOS

Done:
        CALL CloseFile
        LD   C,ACK
        CALL SEROUTC
        LD   HL,msgSucces1
        CALL PrintString0
        CALL PrintFilename
        LD   HL,msgSucces2
        CALL PrintString0
        JP   Exit

FailCreateFile:
        LD   HL,msgFailCre
        CALL PrintString0
        CALL PrintFilename
        LD   HL,msgCRLF
        CALL PrintString0
        JP   Exit

FailWrite:
        LD   HL,msgFailWrt
        JP   Die

NoFileName:
        LD   HL,msgNoFile
        CALL PrintString0
        JP   Exit

Failure:
        LD   HL,msgFailure
        JP   Die

Cancelled:
        LD   HL,msgCancel
        JP   Die

Die:
        CALL PrintString0
        CALL CloseFile
        CALL DeleteFile

Exit:
        LD   SP,(oldSP)
        RET


;
; Waits for up to A seconds for a character to become available and
; returns it in A without echo and Carry clear.
; If timeout then Carry is set.
;
GetCharTmo:
        LD   B,A
GCtmoa:
        PUSH BC
        LD   B,255
GCtmob:
        PUSH BC
        LD   B,255
GCtmoc:
        PUSH BC
        CALL SERSTAT
        CP   00H
        JP   NZ,GotChar
        LD   HL,(0000H)
        LD   HL,(0000H)
        LD   HL,(0000H)
        LD   HL,(0000H)
        LD   HL,(0000H)
        LD   HL,(0000H)
        POP  BC
        DJNZ GCtmoc
        POP  BC
        DJNZ GCtmob
        POP  BC
        DJNZ GCtmoa
        SCF
        RET

GotChar:
        POP  BC
        POP  BC
        POP  BC
        CALL SERIN
        OR   A
        RET


;
; Print message pointed to by HL until 0
;
PrintString0:
        LD   A,(HL)
        OR   A
        RET  Z
        LD   C,A
        CALL CONOUT
        INC  HL
        JP   PrintString0


;
; Prints the B bytes string pointed to by HL, but skips spaces
;
PrintNoSpaceB:
        PUSH BC
        LD   A,(HL)
        LD   C,A
        CP   ' '
        CALL NZ,CONOUT
        POP  BC
        INC  HL
        DJNZ PrintNoSpaceB
        RET


;
; Print filename from default FCB
;
PrintFilename:
        LD   A,(DFCB)
        OR   A
        JP   Z,PFnoDrive
        ADD  A,'@'
        LD   C,A
        CALL CONOUT
        LD   C,':'
        CALL CONOUT

PFnoDrive:
        LD   HL,DFCB+1
        LD   B,8
        CALL PrintNoSpaceB

        LD   C,'.'
        CALL CONOUT

        LD   B,3
        CALL PrintNoSpaceB
        RET


;
; BIOS console entry stubs
; lower bytes fixed, upper byte patched at runtime from (0002H)
;
CONST:  JP   0FF06H
CONIN:  JP   0FF09H
CONOUT: JP   0FF0CH


;
; 8251 direct I/O routines
;

;------------------------------------------------
; SERINIT
; async x16, 8 data bits, no parity, 1 stop bit
; command: Tx enable, Rx enable, RTS, DTR
;------------------------------------------------
SERINIT:
        CALL SERDELAY

; bring 8251 to known state
        LD   A,00H
        OUT  (USARTC),A
        OUT  (USARTC),A
        OUT  (USARTC),A

        LD   A,40H          ; internal reset
        OUT  (USARTC),A

        CALL SERDELAY

        LD   A,4EH          ; async, x16, 8bit, no parity, 1 stop
        OUT  (USARTC),A

        LD   A,37H          ; TxEN, DTR, RxE, RTS
        OUT  (USARTC),A
        RET

;------------------------------------------------
; SERSTAT
; A=00H if no character available
; A<>00H if character available
; 8251 status bit1 = RxRDY
;------------------------------------------------
SERSTAT:
        IN   A,(USARTC)
        AND  02H
        RET

;------------------------------------------------
; SERIN
; wait until one char received, return it in A
;------------------------------------------------
SERIN:
SERIN1:
        IN   A,(USARTC)
        AND  02H
        JP   Z,SERIN1

        IN   A,(USARTD)
        PUSH AF

; read status once more for stability / diagnostics side effect
        IN   A,(USARTC)

        POP  AF
        RET

;------------------------------------------------
; SEROUTC
; send character in C
;------------------------------------------------
SEROUTC:
        PUSH AF
        LD   A,C
        CALL SEROUTA
        POP  AF
        RET

;------------------------------------------------
; SEROUTA
; send character in A
; 8251 status bit0 = TxRDY
;------------------------------------------------
SEROUTA:
        PUSH AF
SEROUT1:
        IN   A,(USARTC)
        AND  01H
        CP   00H
        JP   Z,SEROUT1
        POP  AF
        OUT  (USARTD),A
        RET

;------------------------------------------------
; small delay for 8251 init timing margin
;------------------------------------------------
SERDELAY:
        LD   B,0FFH
SERDLY1:
        DEC  B
        JP   NZ,SERDLY1
        RET


;
; Message strings
;
msgHeader:  DB 'CP/M XR - Xmodem receive',CR,LF,0
msgFailWrt: DB CR,LF,'Failed writing to disk',CR,LF,0
msgFailure: DB CR,LF,'Transmission failed',CR,LF,0
msgCancel:  DB CR,LF,'Transmission cancelled',CR,LF,0
msgSucces1: DB CR,LF,'File ',0
msgSucces2: DB ' received successfully',CR,LF,0
msgFailCre: DB 'Failed creating file named ',0
msgNoFile:  DB 'Filename expected',CR,LF,0
msgCRLF:    DB CR,LF,0

;
; Variables
;
oldSP:    DS 2
retrycnt: DS 1
pktNo:    DS 1
pktNo1c:  DS 1

packet:   DS 1      ; SOH
          DS 1      ; packet number
          DS 1      ; complement
          DS 128    ; data
          DS 1      ; checksum

stack:    DS 256
stackend: EQU $

        END
