;========================================================
; PRIME255.COM
; 2 から 255 までの素数を CP/M コンソールへ表示する
;
; 10K版と違い、扱う数を 8bit に限定している。
; そのため 16bit 比較や大きな10進変換が不要になり、
; コーヒーブレイク向けの短いサンプルにしやすい。
;
; 実行方法:
;   A>ASM PRIME255
;   A>LOAD PRIME255
;   A>PRIME255
;========================================================

        ORG     100H

BDOS    EQU     0005H
CONOUT  EQU     2

;--------------------------------------------------------
; メイン
; B = 調べる数 n
;--------------------------------------------------------

START:
        LD      B,2             ; 最初は 2 から

MAIN_LOOP:
        LD      A,B             ; A = n
        CALL    ISPRIME         ; 素数なら Z=0、合成数なら Z=1
        JR      Z,NEXT_N

        PUSH    BC              ; 表示ルーチンでBを壊すので保存
        LD      A,B
        CALL    PRINT_DEC8      ; Aを10進表示
        CALL    CRLF
        POP     BC

NEXT_N:
        INC     B               ; 次の数へ
        JR      NZ,MAIN_LOOP    ; Bが0に戻ったら 255 まで終了

        RET


;========================================================
; ISPRIME
; A = 調べる数 n
;
; 戻り値:
;   Z=0 : 素数
;   Z=1 : 合成数
;
; 8bit専用の簡単な素数判定。
; 3,5,7,... と奇数だけで割ってみる。
; d >= n まで来たら、割り切れる数がなかったので素数。
;========================================================

ISPRIME:
        CP      2
        JR      Z,PRIME         ; 2は素数

        BIT     0,A
        JR      Z,COMPOSITE     ; 偶数は合成数

        LD      D,A             ; D = n
        LD      C,3             ; C = 割る数 d

TRY_DIV:
        LD      A,C
        CP      D
        JR      NC,PRIME        ; d >= n なら素数

        LD      A,D             ; A = n

SUB_LOOP:
        SUB     C               ; A = A - d
        JR      Z,COMPOSITE     ; ちょうど0なら割り切れた
        JR      NC,SUB_LOOP     ; まだ正なら引き続ける

        INC     C               ; 次の奇数へ
        INC     C
        JR      TRY_DIV

PRIME:
        LD      A,1
        OR      A               ; Z=0
        RET

COMPOSITE:
        XOR     A               ; Z=1
        RET


;========================================================
; PRINT_DEC8
; A = 0～255 の整数を10進表示する
;
; 100を何回引けるか → 百の位
; 10を何回引けるか  → 十の位
; 残り               → 一の位
;========================================================

PRINT_DEC8:
        LD      D,0             ; D=1なら百の位を表示済み
        LD      B,0             ; B=百の位

HUND_LOOP:
        CP      100
        JR      C,HUND_DONE
        SUB     100
        INC     B
        JR      HUND_LOOP

HUND_DONE:
        LD      C,A             ; C=残り
        LD      A,B
        OR      A
        JR      Z,TENS_PREP

        ADD     A,'0'
        CALL    PUTCHAR
        LD      D,1             ; 百の位を表示した

TENS_PREP:
        LD      A,C
        LD      B,0             ; B=十の位

TENS_LOOP:
        CP      10
        JR      C,TENS_DONE
        SUB     10
        INC     B
        JR      TENS_LOOP

TENS_DONE:
        LD      C,A             ; C=一の位
        LD      A,B
        OR      A
        JR      NZ,PRINT_TENS

        LD      A,D
        OR      A
        JR      Z,PRINT_ONES    ; 百の位も十の位も0なら十の位は省略

        LD      A,'0'           ; 例: 101 の十の位 0
        CALL    PUTCHAR
        JR      PRINT_ONES

PRINT_TENS:
        ADD     A,'0'
        CALL    PUTCHAR

PRINT_ONES:
        LD      A,C
        ADD     A,'0'
        CALL    PUTCHAR
        RET


;--------------------------------------------------------
; 改行
;--------------------------------------------------------

CRLF:
        LD      A,0DH
        CALL    PUTCHAR
        LD      A,0AH
        CALL    PUTCHAR
        RET


;--------------------------------------------------------
; PUTCHAR
; A = 表示する文字
;
; BDOS Function 2:
;   C = 2
;   E = 出力文字
;--------------------------------------------------------

PUTCHAR:
        PUSH    BC
        PUSH    DE
        LD      E,A
        LD      C,CONOUT
        CALL    BDOS
        POP     DE
        POP     BC
        RET

        END
