IFDEF VDP
T_ShAddrReadBytes:
	PUSH	HL
	PUSH	BC
	EX	DE,HL
	CALL	T_SetAddrReadHL
	EX	DE,HL
T_ShortReadBytes:
	IN	A,(VDP)
	LD	(HL),A
	INC	HL
	DEC	B
	JP	NZ, T_ShortReadBytes
	POP	BC
	POP	HL
	RET

T_ShAddrWriteBytes:
	PUSH	BC
	LD	B,D
	LD	C,E
	CALL	T_SetAddrWrite
	POP	BC

T_ShortWriteBytes:
	LD	A,(HL)
	OUT	(VDP), A
	INC	HL
	DEC	B
	JP	NZ, T_ShortWriteBytes
	RET

ReadHLEk:
	LD	HL,(SCR_ADR)
ReadHL:
	CALL	T_SetAddrReadHL
	IN	A,(VDP)
	RET

T_SetAddrWriteHL:
	LD	A,H
	OR	40H
	LD	H,A
T_SetAddrReadHL:
	DI
	LD	A,L
	OUT	(VDP+1),A
	LD	A,H
	OUT	(VDP+1),A
  IFDEF INT_ENABLE
	EI
  ENDIF
	RET

WriteHL2:
	PUSH	AF
	DI
	LD	A,L
	OUT	(VDP+1),A
	LD	A,H
	OR	40h
	OUT	(VDP+1),A
  IFDEF INT_ENABLE
	EI
  ENDIF
	POP	AF
	OUT	(VDP),A
	RET

T_SetAddrWrite:
	LD	A,B
	OR	40h
	LD	B,A
T_SetAddrRead:
	DI
	LD	A,C
	OUT	(VDP+1),A
	LD	A,B
	OUT	(VDP+1),A
  IFDEF INT_ENABLE
	EI
  ENDIF
	RET
T_FillHL:
	PUSH	BC
	LD	B,H
	LD	C,L
	LD	E,A
	CALL	T_SetAddrWrite
	POP	BC
	JP	@loop40

T_FillWord:
	PUSH	BC
	LD	B,H
	LD	C,L
	CALL	T_SetAddrWrite
	POP	BC
TFW01:
	LD	A,D
	OUT	(VDP),A
	LD	A,E
	OUT	(VDP),A
	DEC	BC
	LD	A,B
	OR	C
	JP	NZ, TFW01
	RET


; reset registers and clear all 16KB of video memory
T_Reset:
	; blank the screen with 16KB enabled
	LD	B, T_REG_1
	LD	C, T_R1_RAM_16K
	CALL	T_WriteRegValue

	LD	B, T_REG_0
	LD	C, 0
	CALL	T_WriteRegValue

	LD	B, T_REG_7_FG_BG_COLOR
	LD	C, T_TRANSPARENT OR (T_TRANSPARENT SHL 4)
	CALL	T_WriteRegValue

vmem_memset:
	LD	DE, 0			; clear entire VRAM
	LD	BC, 4000h
	XOR	A
	;JMP	T_Fill ; fallthrough

; Fill VRAM
; DE - addr
; BC - count
; A - value
T_Fill:
	PUSH	BC
	LD	B,D
	LD	C,E
	LD	E,A
	CALL	T_SetAddrWrite
	POP	BC
@loop40:
	LD	A,E
	OUT	(VDP),A
	DEC	BC
	LD	A,B
	OR	C
	JP	NZ, @loop40
	RET
T_FillSh:
	PUSH	BC
	LD	B,D
	LD	C,E
	LD	E,A
	CALL	T_SetAddrWrite
	POP	BC
	LD	A,E
FSH01:
	OUT	(VDP),A
	DEC	B
	JP	NZ, FSH01
	RET

T_WriteBytes:
	LD	A,(HL)
	OUT	(VDP),A
	INC	HL
	DEC	DE
	LD	A,D
	OR	E
	JP	NZ,T_WriteBytes
	RET

; C - value
; B - reg
T_WriteRegValue:
	;CALL	T_WriteAddr
	LD	A,C
	DI
	OUT	(VDP+1),A
	LD	A,B
	OR	80H
  IFDEF INT_ENABLE
	EI
  ENDIF
	OUT	(VDP+1),A
	RET
ENDIF

IFDEF VDP
T_InitialiseText80:
	;CALL	T_Reset
	PUSH	AF
	;CALL	vmem_memset


	; non-bitmap color and pattern table configuration
	LD	HL,InitTbl11
	CALL	T_SetRegs

	LD	BC, T_T80_VRAM_PATT_ADDRESS ; load font from address in bc
	CALL	T_SetAddrWrite

	POP	AF
	;CP	80H
  IFDEF MSX
	;JP	Z,font16
	LD	HL, tmsFont
	LD	DE, tmsFontEnd - tmsFont
	CALL	T_WriteBytes
  ELSE
font16:
	LD	HL, tmsFont
	LD	DE, tmsFontEnd - tmsFont ; tmsFontBytes
	CALL	T_WriteBytes
  ENDIF


; Cursor pattern
  IFNDEF	MSX
	LD	HL, T_T80_VRAM_PATT_ADDRESS + 255*16
	LD	A,255
	LD	BC,16
	CALL	T_FillHL
  ELSE
	LD	HL, T_T80_VRAM_PATT_ADDRESS + 255*8
	LD	A,255
	LD	BC,8
	CALL	T_FillHL
  ENDIF
	LD	HL, InitTbl12
	CALL	T_SetRegs

	LD	A,0D0H
	LD	DE, T_T80_VRAM_SPR_ATTR_ADDRESS
	LD	BC, 128
	CALL	T_FILL
	RET
T_SetRegs:
	LD	B,(HL)
	INC	B
	RET	Z
	DEC	B
	INC	HL
	LD	C,(HL)
	INC	HL
	CALL	T_WriteRegValue
	JP	T_SetRegs

InitTbl11:
  IFNDEF MSX
	DB	P9918_REG_57_UNLOCK, P9918_R57_UNLOCK 
	DB	P9918_REG_57_UNLOCK, P9918_R57_UNLOCK
  ENDIF
	DB	T_REG_3_COLOR_TABLE,	T_T80_VRAM_COLOR_ADDRESS / 40h ;				3000h or 1800h MSX
	DB	T_REG_4_PATTERN_TABLE,	T_T80_VRAM_PATT_ADDRESS / 800h ;				2000h or 1000h MSX
	DB	T_REG_2_NAME_TABLE,	LOW ( (T_T80_VRAM_NAME_ADDRESS / 400h) AND 0fh);7Ch OR 3;	0000h
	DB	T_REG_5_SPRITE_ATTR_TABLE, T_T80_VRAM_SPR_ATTR_ADDRESS / 80h;				0A00h + 512 = 0C00h ; 20H
	db	T_REG_6_SPRITE_PATT_TABLE, T_T80_VRAM_SPR_PATT_ADDRESS / 800h;				1000H
	DB	0FFh

InitTbl12:
  IFDEF	MSX
	;DB	T_REG_9,		0 // vdp_set_screen_lines(VDP_SCREEN_LINES_192);
	DB	T_REG_0,		T_R0_EXT_VDP_DISABLE OR T_R0_MODE_TEXT80
    IFDEF INC_TO_ATTR
	DB	T_REG_1,		T_R1_RAM_16K OR T_R1_MODE_TEXT OR T_R1_DISP_ACTIVE OR T_R1_INТЕRLEAVE_COLOR
    ELSE
	DB	T_REG_1,		T_R1_RAM_16K OR T_R1_MODE_TEXT OR T_R1_DISP_ACTIVE; OR T_R1_INТЕRLEAVE_COLOR
    ENDIF
	DB	P9918_REG_49_ENHANCED1,		0	;  set 24 row mode
	DB	P9918_REG_50_ENHANCED2,		10h	;  unset Position-based tile attributes
  ELSE
	DB	T_REG_0,		T_R0_EXT_VDP_DISABLE OR T_R0_MODE_TEXT80 OR T_R0_MODE_TEXT8_16_80
    IFDEF INC_TO_ATTR
	DB	T_REG_1,		T_R1_MODE_TEXT OR T_R1_DISP_ACTIVE OR T_R1_INTERLEAVE_COLOR OR T_R1_SPR_16; OR T_R1_SPR_MAG2
    ELSE
	DB	T_REG_1,		T_R1_MODE_TEXT OR T_R1_DISP_ACTIVE; OR T_R1_SPR_16
    ENDIF
	DB	P9918_REG_49_ENHANCED1,		40h ; // set 30 row mode
	DB	P9918_REG_50_ENHANCED2,		2   ; // set Position-based tile attributes
	DB	P9918_REG_51_MAX_SPRITES,	8   ; // Max sprites
	;DB	P9918_REG_24_PALETTE_SELECT,	20H ; // Use palette 2 for sprites
  ENDIF
	DB	T_REG_7_FG_BG_COLOR,	T_DK_BLUE OR (T_WHITE SHL 4)
	;DB	36h, 3fh
	;DB	37h, 0
	DB	0FFh


ENDIF
