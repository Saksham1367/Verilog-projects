`timescale 1ns/1ps

module fp32_add_sub(
    input [31:0] a,
    input [31:0] b,
    input add_sub_signal,  // 1 = add, 0 = subtract
    output reg invalid,
    output reg overflow,
    output reg underflow,
    output reg inexact,
    output wire exception,
    output reg [31:0] res
);

function [31:0] canonical_qnan;
begin
    canonical_qnan = 32'h7FC0_0000;
end
endfunction

reg sign_a;
reg sign_b;
reg sign_b_eff;
reg sign_large;
reg sign_small;
reg result_sign;

reg [7:0] exp_a;
reg [7:0] exp_b;
reg [7:0] exp_a_eff;
reg [7:0] exp_b_eff;
reg [7:0] exp_large;
reg [7:0] exp_small;
reg [8:0] exp_work;

reg [22:0] frac_a;
reg [22:0] frac_b;

reg [26:0] mant_a;
reg [26:0] mant_b;
reg [26:0] mant_large;
reg [26:0] mant_small;
reg [26:0] mant_small_shifted;
reg [26:0] mant_result;

reg [27:0] math_result;
reg [24:0] rounded_norm;
reg [23:0] rounded_sub;

reg a_is_zero;
reg b_is_zero;
reg a_is_inf;
reg b_is_inf;
reg a_is_nan;
reg b_is_nan;
reg a_is_snan;
reg b_is_snan;

reg guard_bit;
reg round_bit;
reg sticky_bit;
reg sticky_accum;

integer shift_amt;
integer i;

assign exception = invalid | overflow;

always @* begin
    res = 32'd0;
    invalid = 1'b0;
    overflow = 1'b0;
    underflow = 1'b0;
    inexact = 1'b0;

    sign_a = a[31];
    sign_b = b[31];
    sign_b_eff = sign_b ^ (~add_sub_signal & 1'b1);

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
        res = canonical_qnan();
    end else if (a_is_nan || b_is_nan) begin
        res = canonical_qnan();
    end else if (a_is_inf && b_is_inf && (sign_a != sign_b_eff)) begin
        invalid = 1'b1;
        res = canonical_qnan();
    end else if (a_is_inf) begin
        res = {sign_a, 8'hFF, 23'd0};
    end else if (b_is_inf) begin
        res = {sign_b_eff, 8'hFF, 23'd0};
    end else if (a_is_zero && b_is_zero) begin
        res = {(sign_a & sign_b_eff), 31'd0};
    end else if (a_is_zero) begin
        res = {sign_b_eff, b[30:0]};
    end else if (b_is_zero) begin
        res = {sign_a, a[30:0]};
    end else begin
        exp_a_eff = (exp_a == 8'd0) ? 8'd1 : exp_a;
        exp_b_eff = (exp_b == 8'd0) ? 8'd1 : exp_b;
        mant_a = {exp_a != 8'd0, frac_a, 3'b000};
        mant_b = {exp_b != 8'd0, frac_b, 3'b000};

        if ((exp_a_eff > exp_b_eff) || ((exp_a_eff == exp_b_eff) && (mant_a >= mant_b))) begin
            exp_large = exp_a_eff;
            exp_small = exp_b_eff;
            mant_large = mant_a;
            mant_small = mant_b;
            sign_large = sign_a;
            sign_small = sign_b_eff;
        end else begin
            exp_large = exp_b_eff;
            exp_small = exp_a_eff;
            mant_large = mant_b;
            mant_small = mant_a;
            sign_large = sign_b_eff;
            sign_small = sign_a;
        end

        mant_small_shifted = mant_small;
        sticky_accum = 1'b0;
        shift_amt = exp_large - exp_small;

        if (shift_amt > 0) begin
            if (shift_amt >= 27) begin
                sticky_accum = |mant_small_shifted;
                mant_small_shifted = 27'd0;
                if (sticky_accum) begin
                    mant_small_shifted[0] = 1'b1;
                end
            end else begin
                for (i = 0; i < shift_amt; i = i + 1) begin
                    sticky_accum = sticky_accum | mant_small_shifted[0];
                    mant_small_shifted = mant_small_shifted >> 1;
                end
                mant_small_shifted[0] = mant_small_shifted[0] | sticky_accum;
            end
        end

        exp_work = {1'b0, exp_large};
        result_sign = sign_large;

        if (sign_large == sign_small) begin
            math_result = {1'b0, mant_large} + {1'b0, mant_small_shifted};
            if (math_result[27]) begin
                mant_result = math_result[27:1];
                mant_result[0] = mant_result[0] | math_result[0];
                exp_work = exp_work + 9'd1;
            end else begin
                mant_result = math_result[26:0];
            end
        end else begin
            math_result = {1'b0, mant_large} - {1'b0, mant_small_shifted};
            mant_result = math_result[26:0];

            if (mant_result == 27'd0) begin
                result_sign = 1'b0;
                res = 32'd0;
            end else begin
                while (!mant_result[26] && (exp_work > 9'd1)) begin
                    mant_result = mant_result << 1;
                    exp_work = exp_work - 9'd1;
                end
            end
        end

        if (res == 32'd0 && mant_result == 27'd0) begin
            res = {result_sign, 31'd0};
        end else if (res == 32'd0) begin
            guard_bit = mant_result[2];
            round_bit = mant_result[1];
            sticky_bit = mant_result[0];

            if (guard_bit || round_bit || sticky_bit) begin
                inexact = 1'b1;
            end

            if (mant_result[26]) begin
                rounded_norm = {1'b0, mant_result[26:3]};

                if (guard_bit && (round_bit || sticky_bit || rounded_norm[0])) begin
                    rounded_norm = rounded_norm + 25'd1;
                end

                if (rounded_norm[24]) begin
                    rounded_norm = rounded_norm >> 1;
                    exp_work = exp_work + 9'd1;
                end

                if (exp_work >= 9'd255) begin
                    overflow = 1'b1;
                    inexact = 1'b1;
                    res = {result_sign, 8'hFF, 23'd0};
                end else begin
                    res = {result_sign, exp_work[7:0], rounded_norm[22:0]};
                end
            end else begin
                rounded_sub = {1'b0, mant_result[25:3]};
                underflow = 1'b1;

                if (guard_bit && (round_bit || sticky_bit || rounded_sub[0])) begin
                    rounded_sub = rounded_sub + 24'd1;
                end

                if (rounded_sub[23]) begin
                    res = {result_sign, 8'd1, 23'd0};
                end else begin
                    res = {result_sign, 8'd0, rounded_sub[22:0]};
                end
            end
        end
    end
end

endmodule

module Addition_Subtraction(
    input [31:0] a,
    input [31:0] b,
    input add_sub_signal,
    output exception,
    output [31:0] res
);

wire invalid;
wire overflow;
wire underflow;
wire inexact;

fp32_add_sub u_fp32_add_sub (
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

endmodule
