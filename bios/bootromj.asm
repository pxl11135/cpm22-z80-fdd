;************************
;  CP/M BOOT ROM
;  2026/4/7
;  2026/5/9
;  Debug print version
;  by Jun Watanabe
;************************

STATPT  EQU 	0F0H
CMDPT	EQU	0F0H
TRKPT   EQU 	0F1H
SECPT   EQU 	0F2H
DATPT   EQU 	0F3H
CNTPT   EQU 	0F4H

REQTRK	EQU	8200H	; 要求したトラック
REQSEC	EQU	8201H	; 要求したセクタ
CURDSK	EQU	8202H	; 現在ドライブ番号
TALSEC	EQU	8203H	; トータルのセクター数
CURTRK	EQU	8204H

;===================================================
; 0000H  ブートストラップ
;===================================================

        ORG	0000H

START:

        DI
        LD	SP,0FF00H

;--------------------------------
; I/O初期化
;--------------------------------

        LD	A,0FBH
        OUT	(CNTPT),A

        LD	A,8AH
        OUT	(83H),A

        XOR	A
        INC	A
        OUT	(83H),A		; STB High

;--------------------------------
; パラメーター初期化
;--------------------------------

	LD	A,1
	LD	(REQSEC),A

	LD	A,0
	LD	(REQTRK),A
	LD	(CURTRK),A

	LD	A,56
	LD	(TALSEC),A
	LD	HL,0DC00H

;--------------------------------
; CP/MシステムのRAMロード
;--------------------------------

	LD	C,'R'
	CALL	CONOUTJ

	CALL	RSTFD		; レストア処理

	LD	C,'r'
	CALL	CONOUTJ

LD_LP1:
	CALL	READ

	LD	C,'.'
	CALL	CONOUTJ

	LD	A,(TALSEC)
	DEC	A
	LD	(TALSEC),A
	JP	Z,ENDLD

	LD	A,(REQSEC)
	INC	A
	LD	(REQSEC),A
	CP	27
	JP	NZ,LD_LP1

	LD	A,1
	LD	(REQSEC),A	; セクターリセット
	LD	A,(REQTRK)
	INC	A
	LD	(REQTRK),A
	JP	LD_LP1


ENDLD:

	LD	C,'E'
	CALL	CONOUTJ

;--------------------------------
; 8000Hへモニター半分をコピー
;--------------------------------

        LD 	HL,MONITOR
        LD 	DE,8000H
        LD 	BC,MONEND-MONITOR

COPY:

        LD 	A,(HL)
        LD 	(DE),A

        INC 	HL
        INC 	DE

        DEC 	BC
        LD 	A,B
        OR 	C

        JR 	NZ,COPY

	LD	C,'B'
	CALL	CONOUTJ

	JP 8000H	; コントロールを8000H～に切り替える


;--------------------------------
; ディスクリード サブルーチン
;--------------------------------

READ:
	LD	A,0F8H		; モーターを回す
	OUT	(CNTPT),A
	
	LD	A,(REQTRK)
	LD	B,A
	LD	A,(CURTRK)
	CP	B
	JP	Z,NO_SEEK


	LD	A,(REQTRK)	; トラックをシークするため目標トラックに移動する
	OUT	(DATPT),A	; データレジスタにトラック番号を書く

	LD	A,1CH		; シークコマンド
	OUT	(CMDPT),A

SKWAT1:
	IN	A,(STATPT)
	AND	01H
	JP	Z,SKWAT1

SKWAT2:
	IN	A,(STATPT)
	AND	01H
	JP	NZ,SKWAT2

	LD	A,(REQTRK)
	LD	(CURTRK),A

	LD	C,'S'
	CALL	CONOUTJ


NO_SEEK:

	LD	C,128		; セクター長さ	
	LD	A,(REQSEC)
	OUT	(SECPT),A

	LD	A,80H		; リードコマンド発行
	OUT	(CMDPT),A

SKLP2:
	IN	A,(STATPT)
	AND	01H
	JP	Z,SKLP2

LP13:
	IN	A,0F5H		; このポートを読むとCPUがWAITする
	IN	A,(DATPT)

	LD	(HL),A
	INC	HL
	DEC	C
	JP	NZ,LP13

LP12:
	IN	A,(STATPT)
	AND	01H
	JP	NZ,LP12

	RET


;---- RSTFD ドライブのレストア処理 ---------------

RSTFD:

	LD	A,0F8H		; モーターを回す
	OUT	(CNTPT),A
	CALL	MTRWAT
	CALL	MTRWAT
	CALL	MTRWAT

	LD	A,0CH		; レストア処理
	OUT	(CMDPT),A

RESLP:
	IN	A,(STATPT)
	AND	01H
	JP	Z,RESLP

LP1:
	IN	A,(STATPT)
	AND	01H
	JP	NZ,LP1

	CALL	MTRWAT

;	LD	A,0FBH		; モーター停止はしない
;	OUT	(CNTPT),A

	XOR	A
	LD	(CURTRK),A
	RET


;---- MOTOR WAIT --------

MTRWAT:
	PUSH	BC
	LD	BC,0FFFFH

MW1:
	DEC	BC
	LD	A,B	
	OR	C
	JP	NZ,MW1

	POP	BC
	RET


;---------- CONOUTJ -----------------------
; Cレジスターに出力したいASCIIコードが入っている

CONOUTJ:

	IN	A,(82H)
	AND	80H		; RDY/BUSY チェック
	JP	NZ,CONOUTJ

	LD	A,C		; プリンターに出力
	OUT	(80H),A
	NOP
	NOP

	XOR	A		; STBをいったんHigh
	INC	A
	OUT	(83H),A
	NOP
	NOP

	XOR	A		
	OUT	(83H),A		; STBをLOWにする
	NOP
	NOP
	NOP
	NOP

	INC	A		; STBを再度High
	OUT	(83H),A

	XOR	A
	RET


;===================================================
; 8000H モニタ
;===================================================

MONITOR:

        LD 	A,0FBH
        OUT 	(CNTPT),A

        LD 	A,8AH
        OUT 	(83H),A

;--------------------------------
; メモリーバンク切替
;--------------------------------

        LD 	A,0EH
        OUT 	(9CH),A

;--------------------------------
; 0000H設定
;--------------------------------

        LD 	HL,0000H

        LD 	A,0C3H
        LD 	(HL),A
        INC 	HL

        LD 	A,03H
        LD 	(HL),A
        INC 	HL

        LD 	A,0F2H
        LD 	(HL),A

        LD 	A,00H
        LD 	(0003H),A

;--------------------------------
; 0005H設定
;--------------------------------

        LD 	HL,0005H

        LD 	A,0C3H
        LD 	(HL),A
        INC 	HL

        LD 	A,06H
        LD 	(HL),A
        INC 	HL

        LD 	A,0E4H
        LD 	(HL),A

;--------------------------------
; CP/Mへジャンプ
;--------------------------------

        JP 	0000H

MONEND:

        END