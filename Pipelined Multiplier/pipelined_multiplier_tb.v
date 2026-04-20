`timescale 1ns/1ps

module MULTI_32bit_tb;

localparam LATENCY = 2;

reg clk;
reg rst;
reg in_valid;
reg [31:0] a;
reg [31:0] b;

wire out_valid;
wire invalid;
wire overflow;
wire underflow;
wire inexact;
wire [31:0] result;

reg [31:0] expected_result [0:15];
reg expected_invalid [0:15];
reg expected_overflow [0:15];
reg expected_underflow [0:15];

integer send_count;
integer recv_count;
integer failures;

fp32_pipelined_multiplier dut (
    .clk(clk),
    .rst(rst),
    .in_valid(in_valid),
    .a(a),
    .b(b),
    .out_valid(out_valid),
    .invalid(invalid),
    .overflow(overflow),
    .underflow(underflow),
    .inexact(inexact),
    .result(result)
);

always #5 clk = ~clk;

task push_case;
    input [31:0] in_a;
    input [31:0] in_b;
    input [31:0] exp_result;
    input exp_invalid;
    input exp_overflow;
    input exp_underflow;
begin
    @(posedge clk);
    in_valid <= 1'b1;
    a <= in_a;
    b <= in_b;

    expected_result[send_count] = exp_result;
    expected_invalid[send_count] = exp_invalid;
    expected_overflow[send_count] = exp_overflow;
    expected_underflow[send_count] = exp_underflow;
    send_count = send_count + 1;
end
endtask

always @(posedge clk) begin
    if (out_valid) begin
        if ((result !== expected_result[recv_count]) ||
            (invalid !== expected_invalid[recv_count]) ||
            (overflow !== expected_overflow[recv_count]) ||
            (underflow !== expected_underflow[recv_count])) begin
            failures = failures + 1;
            $display("FAIL[%0d]: result=%h invalid=%0d overflow=%0d underflow=%0d inexact=%0d",
                     recv_count, result, invalid, overflow, underflow, inexact);
            $display("         expected=%h invalid=%0d overflow=%0d underflow=%0d",
                     expected_result[recv_count],
                     expected_invalid[recv_count],
                     expected_overflow[recv_count],
                     expected_underflow[recv_count]);
        end
        recv_count = recv_count + 1;
    end
end

initial begin
    clk = 1'b0;
    rst = 1'b1;
    in_valid = 1'b0;
    a = 32'd0;
    b = 32'd0;
    send_count = 0;
    recv_count = 0;
    failures = 0;

    repeat (2) @(posedge clk);
    rst <= 1'b0;

    push_case(32'h3FC0_0000, 32'h4000_0000, 32'h4040_0000, 1'b0, 1'b0, 1'b0); // 1.5 * 2.0 = 3.0
    push_case(32'hC020_0000, 32'h4080_0000, 32'hC120_0000, 1'b0, 1'b0, 1'b0); // -2.5 * 4.0 = -10.0
    push_case(32'h7F80_0000, 32'h0000_0000, 32'h7FC0_0000, 1'b1, 1'b0, 1'b0); // inf * 0 = invalid
    push_case(32'h7F7F_FFFF, 32'h4000_0000, 32'h7F80_0000, 1'b0, 1'b1, 1'b0); // overflow
    push_case(32'h0000_0001, 32'h3F80_0000, 32'h0000_0001, 1'b0, 1'b0, 1'b1); // min subnormal * 1.0

    @(posedge clk);
    in_valid <= 1'b0;
    a <= 32'd0;
    b <= 32'd0;

    repeat (LATENCY + 3) @(posedge clk);

    if (failures == 0 && recv_count == send_count) begin
        $display("pipelined_multiplier_tb: PASS");
    end else begin
        $display("pipelined_multiplier_tb: FAIL (%0d failures, %0d/%0d received)", failures, recv_count, send_count);
        $fatal(1);
    end
end

endmodule
