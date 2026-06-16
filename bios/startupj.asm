;********************************
;*     CPM22 起動プログラム
;*
;*       by Jun Watanabe
;*
;*         STARTUPJ.ASM
;*
;*          2026/2/25
;*          2026/2/26
;*          2026/2/27
;*          2026/2/28
;*          2026/3/2
;********************************


CNTPT	EQU	0F4H


	ORG	8000H

	LD	SP,0FFFFH

	LD	A,0FBH		; FDのI/Oをリセットしてモーターなどを止めたりする
	OUT	(CNTPT),A

	LD	A,8AH		; コントロールレジスタ設定
	OUT	(83H),A


	LD	A,0EH		; メモリーバンク切り替え
	OUT	(9CH),A

	LD	HL,0000H	; 0000H番地からJP F203(WBOOTに飛ぶ)命令を書く
	LD	A,0C3H
	LD	(HL),A
	INC	HL

	LD	A,03H
	LD	(HL),A
	INC	HL

	LD	A,0F2H
	LD	(HL),A
	INC	HL

	LD	A,00H		; 0003Hに現在ディスク番号を入れる
	LD	(HL),A

	INC	HL
	INC	HL

	LD	A,0C3H		; 0005H番地からJP E406(BDOSへ飛ぶ)命令を書く
	LD	(HL),A
	INC	HL

	LD	A,06H
	LD	(HL),A
	INC	HL

	LD	A,0E4H
	LD	(HL),A

	LD	C,0		; C = 00H -> ユーザー0、ドライブA
	LD	SP,0FF00H

	LD	HL,0DC00H	; 転送先
	LD	DE,9000H	; 転送元
	LD	BC,8000		; トータルバイト数

LP_ST	EX	DE,HL
	LD	A,(HL)	
	EX	DE,HL
	LD	(HL),A
	INC	HL
	INC	DE
	DEC	BC
	LD	A,B
	OR	C
	JP	NZ,LP_ST

	JP	0000H

	END


