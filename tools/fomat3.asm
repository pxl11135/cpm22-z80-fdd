;*************************************
;*                                   *
;*    FLOPPY DISK FORMAT PROGRAM     *
;*         2026/2/23       JW        *
;*                                   *
;*************************************


	ORG	8000H

;****** Define Port Adress *****************

STATPT	EQU	0F0H
CMDPT	EQU	0F0H
TRKRPT	EQU	0F1H
SECPT	EQU	0F2H
DATPT	EQU	0F3H
CNTPT	EQU	0F4H
LEDPT	EQU	081H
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



;****** FDD Format Main Routine ********************


;----- ヘッドを目標トラックにシークする ----------
MALP1:
	LD	A,(NTRK)	; SEEK
	OUT	(DATPT),A
	LD	A,1CH		; シークコマンド発行
	OUT	(CMDPT),A
SKLP2:	IN	A,(STATPT)	; MB8877は遅いので最初はBUSYが立つのを待つ
	AND	01H
	JP	Z,SKLP2	
LP12:	IN	A,(STATPT)	; BUSYを見てシーク終了を待つ
	AND	01H
	JP	NZ,LP12
	CALL	MTRWAT

;------ イメージ作成とFDへの書き込み --------------
	CALL	STRKW
	LD	A,1		; 1トラック終了後はセクターを１にリセット
	LD	(NSEC),A

	LD	A,(NTRK)	; 1トラック終了後はトラックインクリメント
	INC	A
	LD	(NTRK),A
	CP	MAXTRK		; 片面トラック終了したかチェック
	JP	NZ,MALP1

;      +++++++ Debug ++++++
	LD	A,02H
	OUT	(LEDPT),A
;      ++++++++++++++++++++	


	XOR	A		; 片面トラック終了時はトラックリセット
	LD	(NTRK),A

	LD	A,(NHED)	; ヘッド番号をインクリメント
	INC	A
	LD	(NHED),A

	LD	B,A
	LD	A,0FCH		; ヘッドの裏面側の物理切り替え
	OUT	(CNTPT),A
	LD	A,B
	
	CP	2		; 裏面の書き込みが終わったら終了処理
	JP	NZ,MALP1

	LD	A,0FBH		; motor stop
	OUT	(CNTPT),A

;      +++++++ Debug ++++++
	LD	A,03H
	OUT	(LEDPT),A
;      ++++++++++++++++++++	

	JP	1033H		; 終了なのでモニターへ戻る






;****** Single Track Write *************************
STRKW:

;****** TRACK IMAGEG MAKE **************************
	LD	HL,9000H	; FD IMAGE START ADDRESS


;------ (GAP0) ---------------
	LD	B,40
	LD	A,0FFH
LP2:	LD	(HL),A	
	INC	HL	
	DEC	B
	JP	NZ,LP2

;------(SYNC0) ---------------
	LD	B,6
	XOR	A
LP3:	LD	(HL),A	
	INC	HL	
	DEC	B
	JP	NZ,LP3

;------(IAM) ---------------
	LD	A,0FCH
	LD	(HL),A	
	INC	HL	

;------ (GAP1) ---------------
	LD	B,26
	LD	A,0FFH
LP4:	LD	(HL),A	
	INC	HL	
	DEC	B
	JP	NZ,LP4

;------ (26 SECTOR WRITE) --------
	LD	C,26
SEC26W:	CALL	SECWR
	DEC	C
	JP	NZ,SEC26W

;------ (GAP4) --------------
	LD	B,247
	LD	A,0FFH
LP5:	LD	(HL),A	
	INC	HL	
	DEC	B
	JP	NZ,LP5



;****** TRACK WRITE!!! ***************
;------ IMAGE WRITE TO FDD ------------

;///// ここから高速ライトルーチンを書く　//////////
	
;------- WRITE START -------------------
	LD	HL,9000H	; FD IMAGE START ADDRESS
	LD	BC,5100		; 5100 BYTE/TRACK

	LD	A,0F4H		; ライトトラックのコマンド発行
	OUT	(CMDPT),A

MANWR1:	IN	A,(STATPT)	; 11 ck コマンド発行後BUSYになるのを待つ
	AND	01H		;  7 ck
	JP	Z,MANWR1	; 10 ck

LP13:	IN	A,0F5H		; 11 ck このポートを読むとCPUがWAITする
	LD	A,(HL)		;  7 ck
	OUT	(DATPT),A	; 11 ck WAIT解除後速やかにデータ出力
	INC	HL		;  6 ck
	DEC	BC		;  6 ck 書く予定のバイト数が終了したか確認
	LD	A,B		;  4 ck この処理は本質的に問題を含んでいる
	OR	C		;  4 ck 
	JP	NZ,LP13		; 10 ck

MANWR2:	IN	A,(STATPT)	; ライトトラックの終了を待つ
	AND	01H
	JP	NZ,MANWR2


;//////// 高速ライトルーチンの終わり ///////////////


	RET


;***********************************************



;************ SECTOR IMAGE WRITE ******************
;------ (SYNC) ----------------
SECWR:	LD	B,6
	XOR	A
LP6:	LD	(HL),A	
	INC	HL	
	DEC	B
	JP	NZ,LP6

;------ (AM1) -----------
	LD	A,0FEH
	LD	(HL),A	
	INC	HL

;------ (ID) -----------
	LD	A,(NTRK)
	LD	(HL),A	
	INC	HL

	LD	A,(NHED)
	LD	(HL),A	
	INC	HL

	LD	A,(NSEC)
	LD	(HL),A	
	INC	HL
	INC	A
	LD	(NSEC),A

	XOR	A
	LD	(HL),A
	INC	HL

;------ (CRC) ----------
	LD	A,0F7H
	LD	(HL),A	
	INC	HL

;------ (GAP2) ---------
	LD	B,11
	LD	A,0FFH
LP7:	LD	(HL),A	
	INC	HL	
	DEC	B
	JP	NZ,LP7

;------ (SYNC2) --------
	LD	B,6
	XOR	A
LP8:	LD	(HL),A	
	INC	HL	
	DEC	B
	JP	NZ,LP8

;------ (AM2) ----------
	LD	A,0FBH
	LD	(HL),A	
	INC	HL

;------ DATA ---------
	LD	B,128
	LD	A,0E5H
LP9:	LD	(HL),A	
	INC	HL	
	DEC	B
	JP	NZ,LP9

;------ CRC ----------
	LD	A,0F7H
	LD	(HL),A	
	INC	HL

;------ (GAP3) ---------
	LD	B,27
	LD	A,0FFH
LP10:	LD	(HL),A	
	INC	HL	
	DEC	B
	JP	NZ,LP10

	RET

;*******************************************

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



