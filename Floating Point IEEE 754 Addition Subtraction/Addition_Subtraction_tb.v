`timescale 1ns/1ps

module Addition_Subtraction_tb;

reg [31:0] a;
reg [31:0] b;
reg add_sub_signal;

wire invalid;
wire overflow;
wire underflow;
wire inexact;
wire exception;
wire [31:0] res;

integer failures;

fp32_add_sub dut (
    .a(a),
    .b(b),
    .add_sub_signal(add_sub_signal),
    .invalid(invalid),
    .overflow(overflow),
    .underflow(underflow),
    .inexact(inexact),
    .exception(exception),
    .res(res)
);

task check_case;
    input [31:0] in_a;
    input [31:0] in_b;
    input in_add;
    input [31:0] exp_res;
    input exp_invalid;
    input exp_overflow;
    input exp_underflow;
    input [255:0] name;
begin
    a = in_a;
    b = in_b;
    add_sub_signal = in_add;
    #1;

    if ((res !== exp_res) ||
        (invalid !== exp_invalid) ||
        (overflow !== exp_overflow) ||
        (underflow !== exp_underflow)) begin
        failures = failures + 1;
        $display("FAIL: %0s", name);
        $display("  a=%h b=%h add=%0d", in_a, in_b, in_add);
        $display("  got: res=%h invalid=%0d overflow=%0d underflow=%0d inexact=%0d",
                 res, invalid, overflow, underflow, inexact);
        $display("  exp: res=%h invalid=%0d overflow=%0d underflow=%0d",
                 exp_res, exp_invalid, exp_overflow, exp_underflow);
    end
end
endtask

initial begin
    failures = 0;

    check_case(32'h3F80_0000, 32'h3F80_0000, 1'b1, 32'h4000_0000, 1'b0, 1'b0, 1'b0, "1.0 + 1.0");
    check_case(32'h4060_0000, 32'h3FA0_0000, 1'b0, 32'h4010_0000, 1'b0, 1'b0, 1'b0, "3.5 - 1.25");
    check_case(32'hC020_0000, 32'h3FA0_0000, 1'b1, 32'hBFA0_0000, 1'b0, 1'b0, 1'b0, "-2.5 + 1.25");
    check_case(32'h7F80_0000, 32'hFF80_0000, 1'b1, 32'h7FC0_0000, 1'b1, 1'b0, 1'b0, "+inf + -inf");
    check_case(32'h7FC0_0001, 32'h3F80_0000, 1'b1, 32'h7FC0_0000, 1'b0, 1'b0, 1'b0, "qnan + 1.0");
    check_case(32'h0000_0001, 32'h0000_0001, 1'b1, 32'h0000_0002, 1'b0, 1'b0, 1'b1, "min subnormal + min subnormal");
    check_case(32'h7F7F_FFFF, 32'h7F7F_FFFF, 1'b1, 32'h7F80_0000, 1'b0, 1'b1, 1'b0, "max finite + max finite");

    if (failures == 0) begin
        $display("Addition_Subtraction_tb: PASS");
    end else begin
        $display("Addition_Subtraction_tb: FAIL (%0d failures)", failures);
        $fatal(1);
    end
end

endmodule
