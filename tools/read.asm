;*************************************
;*                                   *
;*     READ TEST PROGRAM             *
;*        read.asm                   *
;*         2026/2/24       JW        *
;*                                   *
;*************************************


	ORG	8300H

;****** Define Port Adress *****************

STATPT	EQU	0F0H
CMDPT	EQU	0F0H
TRKRPT	EQU	0F1H
SECPT	EQU	0F2H
DATPT	EQU	0F3H
CNTPT	EQU	0F4H
LEDPT	EQU	081H
T_TRK	EQU	50
T_SEC	EQU	20
MAXTRK	EQU	80



;****** Init Parameter **********************************
	LD	A,99H	; PB=OUT, PA&PC=INPUT Debug Port
	OUT	83H,A

;------ トラック、セクター、ヘッドパラメーターを初期化 ------
	XOR	A
	LD	(NTRK),A
	LD	(NHED),A
	INC	A
	LD	(NSEC),A

;------ MOTOR START -------------------
	LD	A,0F8H	; motor start
	OUT	(CNTPT),A
	CALL	MTRWAT	; start up wait
	CALL	MTRWAT
	CALL	MTRWAT

;------ RESTOR -----------------------
	LD	A,0CH		; 最初に1回レストア処理する
	OUT	(CMDPT),A
RESLP:	IN	A,(STATPT)	; MB8877は遅いので最初はBUSYが立つのを待つ
	AND	01H
	JP	Z,RESLP
LP1:	IN	A,(STATPT)	; BUSYを見てレストア終了を待つ
	AND	01H
	JP	NZ,LP1
	CALL	MTRWAT

;      +++++++ Debug ++++++
	LD	A,01H
	OUT	(LEDPT),A
;      ++++++++++++++++++++	


;----- 目標トラックとセクターに書き込む ----------

	LD	A,T_TRK		; 目標トラック
	OUT	(DATPT),A

	LD	A,1CH		; 目標トラックにシークするためシークコマンド
	OUT	(CMDPT),A
SKWAT1:	IN	A,(STATPT)	; MB8877は遅いので最初はBUSYが立つのを待つ
	AND	01H
	JP	Z,SKWAT1

SKWAT2:	IN	A,(STATPT)	; BUSYが終了するのを待つ
	AND	01H
	JP	NZ,SKWAT2

	CALL	MTRWAT

	LD	A,T_SEC		; 目標セクター
	OUT	(SECPT),A


	LD	HL,9000H
	LD	C,128		; セクター長さ	
	
	LD	A,80H		; リードコマンド発行
	OUT	(CMDPT),A

SKLP2:	IN	A,(STATPT)	; MB8877は遅いので最初はBUSYが立つのを待つ
	AND	01H
	JP	Z,SKLP2

LP13:	IN	A,0F5H		; このポートを読むとCPUがWAITする
	LD	A,B 
	IN	A,(DATPT)	; WAIT解除後速やかにデータ読み込み
	LD	(HL),A
	INC	HL
	DEC	C
	JP	NZ,LP13


LP12:	IN	A,(STATPT)	; BUSYを見てライト終了を待つ
	AND	01H
	JP	NZ,LP12



	LD	A,0FBH		; motor stop
	OUT	(CNTPT),A

;      +++++++ Debug ++++++
	LD	A,02H
	OUT	(LEDPT),A
;      ++++++++++++++++++++	

	JP	1033H		; 終了なのでモニターへ戻る






;***** MOTOR WAIT ******
MTRWAT:	LD	BC,0FFFFH
MW1:	DEC	BC
	LD	A,B	
	OR	C
	JP	NZ,MW1
	RET



NTRK	DB	0	; now track no.
NSEC	DB	1	; now sector no.
NHED	DB	0	; Which head (upper or lower) is selected


	END



