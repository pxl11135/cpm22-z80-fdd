;*************************************
;*                                   *
;*    MEMORY COPY PROGRAM            *
;*       COPYMEM.ASM                 *
;*         2026/3/3        JW        *
;*                                   *
;*************************************


	ORG	8200H

	LD	HL,9000H
	LD	DE,0100H
	LD	BC,24600

	LD	A,0EH		; メモリーバンク切り替え
	OUT	(9CH),A

LP1:	LD	A,(HL)
	EX	DE,HL
	LD	(HL),A
	EX	DE,HL
	INC	HL
	INC	DE
	DEC	BC
	LD	A,B
	OR	C
	JP	NZ,LP1

	
	LD	A,06H		; メモリーバンクを戻す
	OUT	(9CH),A

	JP	1033H		; モニターに戻る


	END





