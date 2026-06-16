;**************************************************************
;*
;*        B I O S   J U M P   T A B L E
;*
;**************************************************************
;
BOOT:	JP	BOOTJ		;NOTE WE USE FAKE DESTINATIONS
WBOOT:	JP	WBOOTJ
CONST:	JP	CONSTJ
CONIN:	JP	CONINJ
CONOUT:	JP	CONOUTJ
LIST:	JP	DUMMY_RET
PUNCH:	JP	DUMMY_RET
READER:	JP	DUMMY_RET
HOME:	JP	HOMEJ
SELDSK:	JP	SELDSKJ
SETTRK:	JP	SETTRKJ
SETSEC:	JP	SETSECJ
SETDMA:	JP	STDMAJ
READ:	JP	READJ
WRITE:	JP	WRITEJ
PRSTAT:	JP	DUMMY_RET
SECTRN:	JP	SECTRNJ


DUMMY_RET:

;      +++++++ Debug ++++++
	LD	A,07H
	;OUT	(LEDPT),A
;      ++++++++++++++++++++

	;CALL	MTRWAT
	;CALL	MTRWAT
	;CALL	MTRWAT
	;CALL	MTRWAT
	;CALL	MTRWAT
	;CALL	MTRWAT
	;CALL	MTRWAT
	;CALL	MTRWAT
	;CALL	MTRWAT
	;CALL	MTRWAT

	LD	A,00H

	RET




;****** Define FDD Port Adress *****************

STATPT	EQU	0F0H
CMDPT	EQU	0F0H
TRKRPT	EQU	0F1H
SECPT	EQU	0F2H
DATPT	EQU	0F3H
CNTPT	EQU	0F4H
LEDPT	EQU	081H


;--------- BIOS work area --------------------

CURTRK:	DEFB	0     ; 現在ヘッドがいるトラック
REQTRK:	DEFB	0     ; BDOSが要求したトラック

REQSEC:	DEFB	0     ; BDOSが要求したセクタ

CURDSK:	DEFB	0     ; 現在ドライブ番号

TALSEC:	DEFB	0

DMABUF:	DEFW	0080H ; DMAアドレス保存



;---------- BOOTJ ----------------------------

BOOTJ:

	LD	A,00H		; ドライブA選択のためCレジスタは０に戻しておく
	LD	C,A

	JP	COMMAND		; CCPへジャンプ


;---------- WBOOTJ --------------------------

WBOOTJ:

	LD	SP,0FFFFH

	LD	A,8BH
	OUT	0FBH,A



	LD	A,8AH		; コントロールレジスタ設定
	OUT	(83H),A

	XOR	A		; STBをHighに設定する
	INC	A
	OUT	(83H),A



;      +++++++ Debug ++++++
	LD	A,01H
	OUT	(80H),A
;      ++++++++++++++++++++
	CALL	MTRWAT
	CALL	MTRWAT
	CALL	MTRWAT
	CALL	MTRWAT


;-------------- CCPとBDOSのみ際読み込み -------------


;	LD	HL,0DC00H	; 転送先
;	LD	DE,9000H	; 転送元
;	LD	BC,5631		; CCP+BDOSトータルバイト数
;
;LP_ST	EX	DE,HL
;	LD	A,(HL)	
;	EX	DE,HL
;	LD	(HL),A
;	INC	HL
;	INC	DE
;	DEC	BC
;	LD	A,B
;	OR	C
;	JP	NZ,LP_ST



;--------------------------------
; パラメーター初期化
;--------------------------------

	LD	A,1
	LD	(REQSEC),A
	LD	A,0
	LD	(REQTRK),A
	LD	(CURTRK),A
	LD	A,44		; CCP,BDOSのトータルセクター数
	LD	(TALSEC),A
	LD	HL,0DC00H

	CALL	RSTFD		; FDをレストアしておく

;--------------------------------
; CP/MシステムのRAMロード
;--------------------------------


LD_LP1:
	CALL	READ_B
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





;--------------------------------
; ディスクリード サブルーチン
;--------------------------------

READ_B:
	LD	A,0F8H		; モーターを回す
	OUT	(CNTPT),A
	
	LD	A,(REQTRK)
	LD	B,A
	LD	A,(CURTRK)
	CP	B
	JP	Z,NO_SEEK_B


	LD	A,(REQTRK)	; トラックをシークするため目標トラックに移動する
	OUT	(DATPT),A	; データレジスタにトラック番号を書く

	LD	A,1CH		; 目標トラックにシークするためシークコマンド
	OUT	(CMDPT),A
SKWAT1_B:
	IN	A,(STATPT)	; MB8877は遅いので最初はBUSYが立つのを待つ
	AND	01H
	JP	Z,SKWAT1_B

SKWAT2_B:
	IN	A,(STATPT)	; BUSYが終了するのを待つ
	AND	01H
	JP	NZ,SKWAT2_B

	LD	A,(REQTRK)	; 現在トラックを更新する
	LD	(CURTRK),A


NO_SEEK_B:

	LD	C,128		; セクター長さ	
	LD	A,(REQSEC)
	OUT	(SECPT),A	; セクターポートに読みたいセクターNO.を入れる

	LD	A,80H		; リードコマンド発行
	OUT	(CMDPT),A

SKLP2_B:
	IN	A,(STATPT)	; MB8877は遅いので最初はBUSYが立つのを待つ
	AND	01H
	JP	Z,SKLP2_B

LP13_B:
	IN	A,0F5H		; このポートを読むとCPUがWAITする
	IN	A,(DATPT)	; WAIT解除後速やかにデータ読み込み

	LD	(HL),A
	INC	HL
	DEC	C
	JP	NZ,LP13_B

LP12_B:
	IN	A,(STATPT)	; BUSYを見てリード終了を待つ
	AND	01H
	JP	NZ,LP12_B

	RET



ENDLD:



;---------- ここまでが際読み込みルーチン ----------


	;LD	A,01H
	;OUT	(83H),A		;  STROBE=>H

	;CALL	RSTFD		; FDをレストアしておく

	LD	A,(0003H)		; ログインディスクNO.をCレジスタにセット
	LD	C,A
	LD	B,00H

;--------------------------------
; BDOS entry setup (CP/M必須)
;--------------------------------
    LD A,0C3H        ; JP opcode
    LD (0005H),A

    LD HL,0E406H       ; BDOS開始アドレス
    LD (0006H),HL



	XOR	A


;      +++++++ Debug ++++++
	LD	A,00H
	OUT	(80H),A
;      ++++++++++++++++++++
	CALL	MTRWAT
	CALL	MTRWAT
	CALL	MTRWAT
	CALL	MTRWAT






	JP	COMMAND		; CCPへジャンプ





;================================================
; キーテーブル
; 通常
;================================================
K_TBL:
	DB	'1','q','a','z','9','l'
	DB	'2','w','s','x','0',';'
	DB	'3','e','d','c','-',''''
	DB	'4','r','f','v','=',0DH
	DB	'5','t','g','b','o','.'
	DB	'6','y','h','n','p','/'
	DB	'7','u','j','m','[',20H
	DB	'8','i','k',',',']',08H

;================================================
; シフト時
;================================================
K_TBLS:
	DB	'!','Q','A','Z','(','L'
	DB	'@','W','S','X',')',':'
	DB	'#','E','D','C','_','"'
	DB	'$','R','F','V','+',0DH
	DB	'%','T','G','B','O','>'
	DB	'^','Y','H','N','P','?'
	DB	'&','U','J','M','{',20H
	DB	'*','I','K','<','}',08H


;------------------------------------------------
; READMOD
;   修飾キー状態を読む
;   戻り:
;     E bit0 = 1 なら Shift 押下
;     E bit1 = 1 なら Ctrl  押下
;------------------------------------------------
READMOD:
	IN	A,(0F9H)
	LD	E,00H

	BIT	6,A
	JP	NZ,RM_NO_SHIFT
	SET	0,E
RM_NO_SHIFT:

	BIT	7,A
	JP	NZ,RM_NO_CTRL
	SET	1,E
RM_NO_CTRL:
	RET


;------------------------------------------------
; SCANPRES
;   何かマトリクスキーが押されていれば A=FFH
;   何もなければ A=00H
;   ※ Shift/Ctrl単独は「文字キーなし」とみなす
;------------------------------------------------
SCANPRES:
	PUSH	BC

	LD	B,8
SP_COL:
	LD	A,B
	DEC	A
	OUT	(0F8H),A
	NOP
	NOP
	NOP
	NOP

	IN	A,(0F9H)
	AND	3FH
	CP	3FH
	JP	NZ,SP_HIT

	DEC	B
	JP	NZ,SP_COL

	XOR	A
	POP	BC
	RET

SP_HIT:
	LD	A,0FFH
	POP	BC
	RET


;------------------------------------------------
; SCANKEY
;   1個キーを読んで ASCII を A に返す
;   キーなしなら A=00H
;   Shift/Ctrlを反映済み
;------------------------------------------------
SCANKEY:
	PUSH	HL
	PUSH	DE
	PUSH	BC

	LD	B,8
SK_COL:
	LD	A,B
	DEC	A
	OUT	(0F8H),A
	NOP
	NOP
	NOP
	NOP

	IN	A,(0F9H)
	AND	3FH
	CP	3FH
	JP	NZ,SK_FOUND

	DEC	B
	JP	NZ,SK_COL

	XOR	A
	POP	BC
	POP	DE
	POP	HL
	RET

SK_FOUND:
	;-----------------------------
	; B = 1..8
	; A = row bits (active low)
	;-----------------------------
	LD	D,A		; row保存
	DEC	B		; B = col 0..7

	LD	A,D
	LD	C,0

SK_ROW:
	RRCA
	JP	NC,SK_ROW_OK
	INC	C
	JP	SK_ROW

SK_ROW_OK:
	; index = col*6 + row
	LD	A,B
	ADD	A,A		; *2
	LD	E,A
	ADD	A,A		; *4
	ADD	A,E		; *6
	ADD	A,C		; +row

	LD	E,A
	LD	D,0

	;-----------------------------
	; 修飾キー状態を読む
	;   E(bit0)=Shift, E(bit1)=Ctrl
	; なので一旦別レジスタに退避
	;-----------------------------
	PUSH	DE		; index保存
	CALL	READMOD
	LD	C,E		; C = modifier bits
	POP	DE		; DE = index復帰

	;-----------------------------
	; Shiftの有無でテーブル選択
	;-----------------------------
	BIT	0,C
	JP	Z,SK_NORM_TBL

	LD	HL,K_TBLS
	JP	SK_GET_CHAR

SK_NORM_TBL:
	LD	HL,K_TBL

SK_GET_CHAR:
	ADD	HL,DE
	LD	A,(HL)

	;-----------------------------
	; Ctrl変換
	;-----------------------------
	BIT	1,C
	JP	Z,SK_EXIT

	; a-z → 01H-1AH
	CP	'a'
	JP	C,SK_CTRL_UPPER
	CP	'z'+1
	JP	NC,SK_CTRL_UPPER
	AND	1FH
	JP	SK_EXIT

SK_CTRL_UPPER:
	; A-Z → 01H-1AH
	CP	'A'
	JP	C,SK_CTRL_SYM
	CP	'Z'+1
	JP	NC,SK_CTRL_SYM
	AND	1FH
	JP	SK_EXIT

SK_CTRL_SYM:
	; よく使うものだけ追加対応
	; Ctrl+[  = ESC (1BH)
	CP	'['
	JP	NZ,SK_CTRL_RBR
	LD	A,1BH
	JP	SK_EXIT

SK_CTRL_RBR:
	; Ctrl+]  = GS (1DH)
	CP	']'
	JP	NZ,SK_CTRL_SPC
	LD	A,1DH
	JP	SK_EXIT

SK_CTRL_SPC:
	; Ctrl+Space = NUL (00H)
	CP	20H
	JP	NZ,SK_EXIT
	XOR	A

SK_EXIT:
	POP	BC
	POP	DE
	POP	HL
	RET


;------------------------------------------------
; CONSTJ
;------------------------------------------------
CONSTJ:
	LD	A,0FBH		; motor stop
	OUT	(CNTPT),A

	CALL	SCANKEY
	OR	A
	RET	Z			; A=00H のまま返す

	LD	A,0FFH
	RET


;------------------------------------------------
; CONINJ
;   マトリクス + Shift/Ctrl対応
;------------------------------------------------
CONINJ:
	PUSH	DE

;-----------------------
; いま押されているキーを待つ
;-----------------------
WAIT_KEY:
	CALL	SCANKEY
	OR	A
	JP	Z,WAIT_KEY

	LD	D,A		; 候補文字保存

	CALL	DLY		; 押しデバウンス

	CALL	SCANKEY
	CP	D
	JP	NZ,WAIT_KEY	; 同じキーでなければやり直し

;-----------------------
; 離されるまで待つ
;-----------------------
WAIT_RELEASE:
	CALL	SCANPRES
	OR	A
	JP	NZ,WAIT_RELEASE

	CALL	DLY		; 離しデバウンス

	CALL	SCANPRES
	OR	A
	JP	NZ,WAIT_RELEASE

	LD	A,D

	POP	DE
	RET


;------------------------------------------------
; DLY
;------------------------------------------------
DLY:
	PUSH	BC
	LD	BC,2500
DLY1:
	DEC	BC
	LD	A,B
	OR	C
	JP	NZ,DLY1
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

;---------- HOMEJ -----------------------
HOMEJ:
	CALL	RSTFD		; FDをレストア

	XOR	A
	LD	(CURTRK),A
	LD	(REQTRK),A

	RET


; ===== 最小構成 DPH ===== 構造体なので順番変えたり削除すると動作不能になる

DPB0:
	DEFW	26	; SPT  (sectors per track)
	DEFB	3	; BSH  (block shift)
	DEFB	7	; BLM  (block mask)
	DEFB	0	; EXM
	DEFW	252	; DSM  (total blocks-1)
	DEFW	31	; DRM  (directory entries-1)
	DEFB	0C0H	; AL0
	DEFB	00H	; AL1
	DEFW	0	; CKS
	DEFW	3	; OFF  (reserved tracks)

CSV0:	DEFS	32	; チェックベクタ
ALV0:	DEFS	32	; アロケーションベクタ


DIRBUF0:   DEFS 128

DPH0:
	DEFW	XLT26	; XLT
	DEFW	0
	DEFW	0
	DEFW	0
	DEFW	DIRBUF0    ; ここが重要
	DEFW	DPB0
	DEFW	CSV0
	DEFW	ALV0


XLT26:

          ; skew = 6, 26 sectors/track
	DEFB	1,7,13,19,25,5,11,17,23,3,9,15,21
	DEFB	2,8,14,20,26,6,12,18,24,4,10,16,22

; skew = 3
;DEFB 1,4,7,10,13,16,19,22,25,2,5,8,11
;DEFB 14,17,20,23,26,3,6,9,12,15,18,21,24



;------- SELDSKJ ---------------------

SELDSKJ:

	LD	A,C		; Cレジスタに次のセクター番号がはいってきて呼ばれる
	LD	(CURDSK),A
	LD	HL,DPH0		; HL に DPH のアドレスを返す
	XOR	A
	RET

;------- SETTRKJ ----------------------

SETTRKJ:

	LD	A,C		; BC = トラック番号
	LD	(REQTRK),A
	XOR	A
	RET

;------- SETSECJ ----------------------

SETSECJ:

	LD	A,C		; BC = セクタ番号
	LD	(REQSEC),A
	XOR	A
	RET





;--- STDMAJ、混乱しやすいのでよく頭を整理すること

; 以下がデジタルリサーチのCPMマニュアルからの抜粋でこれが正しい
;                SETDMA:
;                ;SET DMA ADDRESS GIVEN BY BC
; 002E 60        MOVH,B
; 002F 69        MOVL,C
; 0030 227501    SHLDDMAADR
; 0033 C9        RET


STDMAJ:


	LD	H,B
	LD	L,C
	LD	(DMABUF),HL	; なんかこのZ80のコードの書き方は違和感がある
				; この書き方で8080のSHLDと等価になる
	XOR	A
	RET



;---- RSTFD ドライブのレストア処理 ---------------

RSTFD:

	LD	A,0F8H		; モーターを回す
	OUT	(CNTPT),A
	CALL	MTRWAT		; start up wait
	CALL	MTRWAT
	CALL	MTRWAT

	LD	A,0CH		; 最初に1回レストア処理する
	OUT	(CMDPT),A
RESLP:	IN	A,(STATPT)	; MB8877は遅いので最初はBUSYが立つのを待つ
	AND	01H
	JP	Z,RESLP
LP1:	IN	A,(STATPT)	; BUSYを見てレストア終了を待つ
	AND	01H
	JP	NZ,LP1
	CALL	MTRWAT

	LD	A,0FBH		; モーターを止める
	OUT	(CNTPT),A

	LD	A,00H
	RET


;----- READJ -------------------

READJ:

	PUSH	HL
	PUSH	BC
	LD	A,0F8H		; モーターを回す
	OUT	(CNTPT),A
	;CALL	MTRWAT		; start up wait
	
	LD	A,(REQTRK)
	LD	B,A
	LD	A,(CURTRK)
	CP	B
	JP	Z,NO_SEEK


	LD	A,(REQTRK)	; トラックをシークするため目標トラックに移動する
	OUT	(DATPT),A	; データレジスタにトラック番号を書く

	LD	A,1CH		; 目標トラックにシークするためシークコマンド
	OUT	(CMDPT),A
SKWAT1:	IN	A,(STATPT)	; MB8877は遅いので最初はBUSYが立つのを待つ
	AND	01H
	JP	Z,SKWAT1

SKWAT2:	IN	A,(STATPT)	; BUSYが終了するのを待つ
	AND	01H
	JP	NZ,SKWAT2

	LD	A,(REQTRK)	; 現在トラックを更新する
	LD	(CURTRK),A

;	OUT	(LEDPT),A	; トラックモニター
	
	;CALL	MTRWAT


NO_SEEK:

	;LD	HL,DIRBUF0
	LD	HL,(DMABUF)	
	LD	C,128		; セクター長さ	
	LD	A,(REQSEC)
	OUT	(SECPT),A	; セクターポートに読みたいセクターNO.を入れる

	LD	A,80H		; リードコマンド発行
	OUT	(CMDPT),A

SKLP2:	IN	A,(STATPT)	; MB8877は遅いので最初はBUSYが立つのを待つ
	AND	01H
	JP	Z,SKLP2

LP13:	IN	A,0F5H		; このポートを読むとCPUがWAITする
	IN	A,(DATPT)	; WAIT解除後速やかにデータ読み込み

	;LD	A,0E5H		; ★テストのためにE5Hだけを送る

	LD	(HL),A
	INC	HL
	DEC	C
	JP	NZ,LP13

LP12:	IN	A,(STATPT)	; BUSYを見てライト終了を待つ
	AND	01H
	JP	NZ,LP12


;JP_RD2	
	;LD	A,0FBH		; モーターを止める
	;OUT	(CNTPT),A

	POP	BC
	POP	HL
	LD	A,00H
	RET


;---------- WRITEJ -------------------------
WRITEJ:

	PUSH	HL
	PUSH	BC
	LD	A,0F8H		; モーターを回す
	OUT	(CNTPT),A
	;CALL	MTRWAT		; start up wait
	
	LD	A,(REQTRK)
	LD	B,A
	LD	A,(CURTRK)
	CP	B
	JP	Z,NO_SEEK2


	LD	A,(REQTRK)	; トラックをシークするため目標トラックに移動する
	OUT	(DATPT),A	; データレジスタにトラック番号を書く

	LD	A,1CH		; 目標トラックにシークするためシークコマンド
	OUT	(CMDPT),A
SKWAT3:	IN	A,(STATPT)	; MB8877は遅いので最初はBUSYが立つのを待つ
	AND	01H
	JP	Z,SKWAT3

SKWAT4:	IN	A,(STATPT)	; BUSYが終了するのを待つ
	AND	01H
	JP	NZ,SKWAT4

	LD	A,(REQTRK)	; 現在トラックを更新する
	LD	(CURTRK),A

;	OUT	(LEDPT),A	; トラックモニター
	
	;CALL	MTRWAT


NO_SEEK2:

	;LD	HL,DIRBUF0
	LD	HL,(DMABUF)	; DMAバッファの先頭アドレスをHLに入れる
	LD	B,128		; セクター長さ	
	LD	A,(REQSEC)
	OUT	(SECPT),A	; セクターポートに読みたいセクターNO.を入れる


	;OUT	(LEDPT),A	; セクターモニター


	LD	A,0A0H		; ライトコマンド発行
	OUT	(CMDPT),A

SKLP3:	IN	A,(STATPT)	; MB8877は遅いので最初はBUSYが立つのを待つ
	AND	01H
	JP	Z,SKLP3

WRLP1:	IN	A,0F5H		; このポートを読むとCPUがWAITする
	LD	A,(HL) 
	OUT	(DATPT),A	; WAIT解除後速やかにデータ出力
	INC	HL
	DEC	B
	JP	NZ,WRLP1


WRLP2:	IN	A,(STATPT)	; BUSYを見てライト終了を待つ
	AND	01H
	JP	NZ,WRLP2

	;LD	A,0FBH		; motor stop
	;OUT	(CNTPT),A

	POP	BC
	POP	HL
	LD	A,00H
	RET


;------ SECTRNJ ---------------


; デジタルリサーチのCPMマニュアルによると以下の内容だけでよい
; セクターのリセットやトラックインクリメントをBIOSがやってはいけない

;                SECTRAN:
;                ;TRANSLATE SECTOR NUMBER BC
; 0034 60        MOVH,B
; 0035 69        MOVL,C
; 0036 C9        RET

;               SECTRAN:
;                ;TRANSLATE SECTOR BC USING TABLE AT DE
; 17B1 0600      MVI B,0 ;DOUBLE PRECISION SECTOR NUMBER IN BC
; 17B3 EB        XCHG ;TRANSLATE TABLE ADDRESS TO HL
; 17B4 09        DAD B ;TRANSLATE(SECTOR) ADDRESS
; 17B5 7E        MOVA,M ;TRANSLATED SECTOR NUMBER TO A
; 17B6 326B18    STA IOS
; 17B9 6F        MOVL,A ;RETURN SECTOR NUMBER IN L
; 17BA C9        RET





;SECTRNJ:

    ; BC = logical sector
    ; HL = physical sector (1..SPT)

;	LD	H,B
;	LD	L,C
;	RET	

; --- スキュー有のSECTRNJ -------

;SECTRNJ:
	; BC = logical sector
	; DE = translate table
	; HL ← physical sector

;	EX	DE,HL      ; HL = table address
;	ADD	HL,BC      ; HL = table + index
;	LD	L,(HL)     ; physical sector
;	LD	H,0
;	RET

SECTRNJ:
	LD	B,0
	EX	DE,HL
	ADD	HL,BC
	LD	A,(HL)
	LD	(REQSEC),A
	LD	L,A
	RET


;---- MOTOR WAIT --------
MTRWAT:	PUSH	BC
	LD	BC,0FFFFH
MW1:	DEC	BC
	LD	A,B	
	OR	C
	JP	NZ,MW1
	POP	BC
	RET





DEBUGG:

	LD	HL,(LOGIN)
	
;      +++++++ Debug ++++++
	LD	A,07H
	;OUT	(LEDPT),A
;      ++++++++++++++++++++
	CALL	MTRWAT
	CALL	MTRWAT
	CALL	MTRWAT
	CALL	MTRWAT



	;JP	BUG1


;
;*
;******************   E N D   O F   C P / M   *****************
;*

END