module dpram_be_1024x16
(
	input         clock,

	input	  [9:0] address_a,
	input	  [1:0] byteena_a,
	input	 [15:0] data_a,
	input         wren_a,
	output [15:0] q_a,

	input	  [9:0] address_b,
	input	  [1:0] byteena_b,
	input	 [15:0] data_b,
	input	        wren_b,
	output [15:0] q_b
);

`ifdef GOWIN_DPB_BE
// One Gowin block ram per 1024x16. Synthesis only infers byte writes as two half
// used block rams. In 16 bit mode the lowest two address bits of the primitive are
// the byte enables. Same read behaviour as dpram.v: the output keeps its value
// during a write on the same port.
DPB #(
	.READ_MODE0  (1'b0  ),
	.READ_MODE1  (1'b0  ),
	.WRITE_MODE0 (2'b00 ),
	.WRITE_MODE1 (2'b00 ),
	.BIT_WIDTH_0 (16    ),
	.BIT_WIDTH_1 (16    ),
	.BLK_SEL_0   (3'b000),
	.BLK_SEL_1   (3'b000),
	.RESET_MODE  ("SYNC")
) ram (
	.CLKA   (clock),
	.CEA    (1'b1),
	.OCEA   (1'b1),
	.RESETA (1'b0),
	.WREA   (wren_a),
	.BLKSELA(3'b000),
	.ADA    ({address_a, 2'b00, byteena_a}),
	.DIA    (data_a),
	.DOA    (q_a),
	.CLKB   (clock),
	.CEB    (1'b1),
	.OCEB   (1'b1),
	.RESETB (1'b0),
	.WREB   (wren_b),
	.BLKSELB(3'b000),
	.ADB    ({address_b, 2'b00, byteena_b}),
	.DIB    (data_b),
	.DOB    (q_b)
);
`else
dpram #(10,8) ram_l
(
	.clock(clock),
	.address_a(address_a),
	.data_a(data_a[7:0]),
	.wren_a(byteena_a[0] & wren_a),
	.q_a(q_a[7:0]),
	.address_b(address_b),
	.data_b(data_b[7:0]),
	.wren_b(byteena_b[0] & wren_b),
	.q_b(q_b[7:0])
);

dpram #(10,8) ram_u
(
	.clock(clock),
	.address_a(address_a),
	.data_a(data_a[15:8]),
	.wren_a(byteena_a[1] & wren_a),
	.q_a(q_a[15:8]),
	.address_b(address_b),
	.data_b(data_b[15:8]),
	.wren_b(byteena_b[1] & wren_b),
	.q_b(q_b[15:8])
);
`endif

endmodule
