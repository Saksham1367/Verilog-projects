`timescale 1ns/1ps

module fp32_mul_core(
    input [31:0] a,
    input [31:0] b,
    output reg invalid,
    output reg overflow,
    output reg underflow,
    output reg inexact,
    output wire exception,
    output reg [31:0] result
);

function [31:0] canonical_qnan;
begin
    canonical_qnan = 32'h7FC0_0000;
end
endfunction

reg sign_a;
reg sign_b;
reg result_sign;

reg [7:0] exp_a;
reg [7:0] exp_b;
reg [22:0] frac_a;
reg [22:0] frac_b;

reg a_is_zero;
reg b_is_zero;
reg a_is_inf;
reg b_is_inf;
reg a_is_nan;
reg b_is_nan;
reg a_is_snan;
reg b_is_snan;

reg [7:0] exp_a_eff;
reg [7:0] exp_b_eff;
reg [23:0] mant_a;
reg [23:0] mant_b;

reg [47:0] product;
reg [47:0] norm_product;
reg [24:0] rounded_norm;
reg [23:0] rounded_sub;

reg guard_bit;
reg round_bit;
reg sticky_bit;
reg sticky_accum;

integer exp_work;
integer shift_amt;
integer i;

assign exception = invalid | overflow;

always @* begin
    result = 32'd0;
    invalid = 1'b0;
    overflow = 1'b0;
    underflow = 1'b0;
    inexact = 1'b0;

    sign_a = a[31];
    sign_b = b[31];
    result_sign = sign_a ^ sign_b;

    exp_a = a[30:23];
    exp_b = b[30:23];
    frac_a = a[22:0];
    frac_b = b[22:0];

    a_is_zero = (exp_a == 8'd0) && (frac_a == 23'd0);
    b_is_zero = (exp_b == 8'd0) && (frac_b == 23'd0);
    a_is_inf = (exp_a == 8'hFF) && (frac_a == 23'd0);
    b_is_inf = (exp_b == 8'hFF) && (frac_b == 23'd0);
    a_is_nan = (exp_a == 8'hFF) && (frac_a != 23'd0);
    b_is_nan = (exp_b == 8'hFF) && (frac_b != 23'd0);
    a_is_snan = a_is_nan && !frac_a[22];
    b_is_snan = b_is_nan && !frac_b[22];

    if (a_is_snan || b_is_snan) begin
        invalid = 1'b1;
        result = canonical_qnan();
    end else if (a_is_nan || b_is_nan) begin
        result = canonical_qnan();
    end else if ((a_is_inf && b_is_zero) || (a_is_zero && b_is_inf)) begin
        invalid = 1'b1;
        result = canonical_qnan();
    end else if (a_is_inf || b_is_inf) begin
        result = {result_sign, 8'hFF, 23'd0};
    end else if (a_is_zero || b_is_zero) begin
        result = {result_sign, 31'd0};
    end else begin
        exp_a_eff = (exp_a == 8'd0) ? 8'd1 : exp_a;
        exp_b_eff = (exp_b == 8'd0) ? 8'd1 : exp_b;
        mant_a = {exp_a != 8'd0, frac_a};
        mant_b = {exp_b != 8'd0, frac_b};

        product = mant_a * mant_b;
        norm_product = product;
        sticky_accum = 1'b0;
        exp_work = exp_a_eff + exp_b_eff - 127;

        if (norm_product[47]) begin
            sticky_accum = norm_product[0];
            norm_product = norm_product >> 1;
            exp_work = exp_work + 1;
        end else begin
            while (!norm_product[46] && (norm_product != 48'd0) && (exp_work > 1)) begin
                norm_product = norm_product << 1;
                exp_work = exp_work - 1;
            end
        end

        if ((exp_work < 1) && (norm_product != 48'd0)) begin
            shift_amt = 1 - exp_work;
            if (shift_amt >= 48) begin
                sticky_accum = sticky_accum | (|norm_product);
                norm_product = 48'd0;
            end else begin
                for (i = 0; i < shift_amt; i = i + 1) begin
                    sticky_accum = sticky_accum | norm_product[0];
                    norm_product = norm_product >> 1;
                end
            end
            exp_work = 1;
        end

        if (norm_product == 48'd0) begin
            result = {result_sign, 31'd0};
        end else begin
            guard_bit = norm_product[22];
            round_bit = norm_product[21];
            sticky_bit = sticky_accum | (|norm_product[20:0]);

            if (guard_bit || round_bit || sticky_bit) begin
                inexact = 1'b1;
            end

            if (norm_product[46]) begin
                rounded_norm = {1'b0, norm_product[46:23]};

                if (guard_bit && (round_bit || sticky_bit || rounded_norm[0])) begin
                    rounded_norm = rounded_norm + 25'd1;
                end

                if (rounded_norm[24]) begin
                    rounded_norm = rounded_norm >> 1;
                    exp_work = exp_work + 1;
                end

                if (exp_work >= 255) begin
                    overflow = 1'b1;
                    inexact = 1'b1;
                    result = {result_sign, 8'hFF, 23'd0};
                end else begin
                    result = {result_sign, exp_work[7:0], rounded_norm[22:0]};
                end
            end else begin
                rounded_sub = {1'b0, norm_product[45:23]};
                underflow = 1'b1;

                if (guard_bit && (round_bit || sticky_bit || rounded_sub[0])) begin
                    rounded_sub = rounded_sub + 24'd1;
                end

                if (rounded_sub[23]) begin
                    result = {result_sign, 8'd1, 23'd0};
                end else begin
                    result = {result_sign, 8'd0, rounded_sub[22:0]};
                end
            end
        end
    end
end

endmodule

module fp32_pipelined_multiplier(
    input clk,
    input rst,
    input in_valid,
    input [31:0] a,
    input [31:0] b,
    output reg out_valid,
    output reg invalid,
    output reg overflow,
    output reg underflow,
    output reg inexact,
    output reg [31:0] result
);

reg [31:0] a_s1;
reg [31:0] b_s1;
reg valid_s1;

reg [31:0] result_s2;
reg invalid_s2;
reg overflow_s2;
reg underflow_s2;
reg inexact_s2;
reg valid_s2;

wire [31:0] core_result;
wire core_invalid;
wire core_overflow;
wire core_underflow;
wire core_inexact;
wire core_exception;

fp32_mul_core u_fp32_mul_core (
    .a(a_s1),
    .b(b_s1),
    .invalid(core_invalid),
    .overflow(core_overflow),
    .underflow(core_underflow),
    .inexact(core_inexact),
    .exception(core_exception),
    .result(core_result)
);

always @(posedge clk) begin
    if (rst) begin
        a_s1 <= 32'd0;
        b_s1 <= 32'd0;
        valid_s1 <= 1'b0;
        result_s2 <= 32'd0;
        invalid_s2 <= 1'b0;
        overflow_s2 <= 1'b0;
        underflow_s2 <= 1'b0;
        inexact_s2 <= 1'b0;
        valid_s2 <= 1'b0;
        result <= 32'd0;
        invalid <= 1'b0;
        overflow <= 1'b0;
        underflow <= 1'b0;
        inexact <= 1'b0;
        out_valid <= 1'b0;
    end else begin
        a_s1 <= a;
        b_s1 <= b;
        valid_s1 <= in_valid;

        result_s2 <= core_result;
        invalid_s2 <= core_invalid;
        overflow_s2 <= core_overflow;
        underflow_s2 <= core_underflow;
        inexact_s2 <= core_inexact;
        valid_s2 <= valid_s1;

        result <= result_s2;
        invalid <= invalid_s2;
        overflow <= overflow_s2;
        underflow <= underflow_s2;
        inexact <= inexact_s2;
        out_valid <= valid_s2;
    end
end

endmodule

module MULTI_32bit(
    input clk,
    input rst,
    input [31:0] A,
    input [31:0] B,
    output [31:0] F
);

wire out_valid_unused;
wire invalid_unused;
wire overflow_unused;
wire underflow_unused;
wire inexact_unused;

fp32_pipelined_multiplier u_fp32_pipelined_multiplier (
    .clk(clk),
    .rst(rst),
    .in_valid(1'b1),
    .a(A),
    .b(B),
    .out_valid(out_valid_unused),
    .invalid(invalid_unused),
    .overflow(overflow_unused),
    .underflow(underflow_unused),
    .inexact(inexact_unused),
    .result(F)
);

endmodule
