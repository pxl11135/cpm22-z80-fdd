;*******************************************
;*        SYSTEM BOOT FD Maker
;*          MAKEBOOT.ASM
;*           2026/4/9
;*           2026/5/9
;*          by J.Watanabe
;*******************************************

;****** Define FDD Port Adress *****************

STATPT  EQU 0F0H
CMDPT   EQU 0F0H
TRKRPT  EQU 0F1H
SECPT   EQU 0F2H
DATPT   EQU 0F3H
CNTPT   EQU 0F4H

;****** CP/M BDOS ******************************

BDOS    EQU 0005H
CONIN   EQU 1
CONOUT  EQU 2
PRINT   EQU 9

        ORG     0100H

START:
        ;--------------------------------
        ; 注意表示
        ;--------------------------------
        LD      DE,MSG1
        LD      C,PRINT
        CALL    BDOS

        LD      DE,MSG2
        LD      C,PRINT
        CALL    BDOS

        ;--------------------------------
        ; Y/N 入力待ち
        ;--------------------------------
WAITKEY:
        LD      C,CONIN
        CALL    BDOS           ; Aに入力文字
        CP      'Y'
        JP      Z,GO
        CP      'y'
        JP      Z,GO
        CP      'N'
        JP      Z,ABORT
        CP      'n'
        JP      Z,ABORT
        JP      WAITKEY

ABORT:
        LD      DE,MSG_ABORT
        LD      C,PRINT
        CALL    BDOS
        RET

GO:
        LD      DE,MSG_GO
        LD      C,PRINT
        CALL    BDOS

        LD      HL,09000H      ; CP/Mオリジナルイメージの開始アドレス

        LD      A,56           ; CP/Mが収まるセクター数
        LD      (TALSEC),A

        LD      A,0            ; 最初のトラック初期化
        LD      (REQTRK),A
        LD      (CURTRK),A

        LD      A,1            ; 最初のセクター初期化
        LD      (REQSEC),A

        LD      A,0F8H         ; モーターを回す
        OUT     (CNTPT),A
        CALL    MTRWAT         ; start up wait
        CALL    MTRWAT
        CALL    MTRWAT

        LD      A,0CH          ; 最初に1回レストア処理する
        OUT     (CMDPT),A

RESLP:
        IN      A,(STATPT)     ; 最初はBUSYが立つのを待つ
        AND     01H
        JP      Z,RESLP

LP1:
        IN      A,(STATPT)     ; BUSYを見てレストア終了を待つ
        AND     01H
        JP      NZ,LP1

        ; 必要ならここでモーター待ち
        CALL    MTRWAT

MK_LP1:
        CALL    WRITEJ

        LD      A,(TALSEC)
        DEC     A
        LD      (TALSEC),A
        JP      Z,MK_END

        LD      A,(REQSEC)
        INC     A
        LD      (REQSEC),A
        CP      27
        JP      NZ,MK_LP1

        LD      A,1
        LD      (REQSEC),A

        LD      A,(REQTRK)
        INC     A
        LD      (REQTRK),A

        JP      MK_LP1

MK_END:
        LD      A,0FBH         ; モーターを止める
        OUT     (CNTPT),A

        LD      DE,MSG_DONE
        LD      C,PRINT
        CALL    BDOS

        JP      0000H


;---------- WRITEJ サブルーチン -------------------------
WRITEJ:
        LD      A,0F8H         ; モーターを回す
        OUT     (CNTPT),A

        LD      A,(REQTRK)
        LD      B,A
        LD      A,(CURTRK)
        CP      B
        JP      Z,NO_SEEK2

        LD      A,(REQTRK)     ; トラックをシークするため目標トラックに移動する
        OUT     (DATPT),A      ; データレジスタにトラック番号を書く

        LD      A,1CH          ; 目標トラックにシークするためシークコマンド
        OUT     (CMDPT),A

SKWAT3:
        IN      A,(STATPT)     ; 最初はBUSYが立つのを待つ
        AND     01H
        JP      Z,SKWAT3

SKWAT4:
        IN      A,(STATPT)     ; BUSYが終了するのを待つ
        AND     01H
        JP      NZ,SKWAT4

        LD      A,(REQTRK)     ; 現在トラックを更新する
        LD      (CURTRK),A

NO_SEEK2:
        LD      B,128          ; セクター長さ
        LD      A,(REQSEC)
        OUT     (SECPT),A      ; セクターポートに書くセクターNO.を入れる

        LD      A,0A0H         ; ライトコマンド発行
        OUT     (CMDPT),A

SKLP3:
        IN      A,(STATPT)     ; 最初はBUSYが立つのを待つ
        AND     01H
        JP      Z,SKLP3

WRLP1:
        IN      A,0F5H         ; このポートを読むとCPUがWAITする
        LD      A,(HL)
        OUT     (DATPT),A      ; WAIT解除後速やかにデータ出力
        INC     HL
        DEC     B
        JP      NZ,WRLP1

WRLP2:
        IN      A,(STATPT)     ; BUSYを見てライト終了を待つ
        AND     01H
        JP      NZ,WRLP2

        RET


;---- MOTOR WAIT --------
MTRWAT:
        PUSH    BC
        LD      BC,0FFFFH
MW1:
        DEC     BC
        LD      A,B
        OR      C
        JP      NZ,MW1
        POP     BC
        RET


;---- Messages ----------
MSG1:
        DEFB    0DH,0AH,'*** MAKEBOOT ***',0DH,0AH,'$'

MSG2:
        DEFB    'Place original CP/M image at 9000H before run.',0DH,0AH
        DEFB    'Continue ? (Y/N) $'

MSG_ABORT:
        DEFB    0DH,0AH,'Aborted.',0DH,0AH,'$'

MSG_GO:
        DEFB    0DH,0AH,'Writing system tracks...',0DH,0AH,'$'

MSG_DONE:
        DEFB    0DH,0AH,'Completed.',0DH,0AH,'$'


CURTRK: DEFB    0     ; 現在ヘッドがいるトラック
REQTRK: DEFB    0     ; 要求したトラック
REQSEC: DEFB    0     ; 要求したセクタ
CURDSK: DEFB    0     ; 現在ドライブ番号
TALSEC: DEFB    0     ; 書いたセクターのカウンター用

CR      EQU     0DH
LF      EQU     0AH

        END