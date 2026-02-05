module rns1_multiplier (
    input clk, reset,
    input [31:0] x, y,
    output [63:0] out
);

    // Moduli and partial products
    parameter M1 = 65536;
    parameter M2 = 65537;
    parameter M3 = 131071;
    parameter M4 = 132001;
    parameter M5 = 262143;
    parameter M = M1 * M2 * M3 * M4 * M5;
    parameter M1_partial = M / M1;
    parameter M2_partial = M / M2;
    parameter M3_partial = M / M3;
    parameter M4_partial = M / M4;
    parameter M5_partial = M / M5;
    parameter M1_inverse = 41057;
    parameter M2_inverse = 27822;
    parameter M3_inverse = 68871;
    parameter M4_inverse = 64671;
    parameter M5_inverse = 244742;

    wire [1:0] operation;
    wire [63:0] pp1, pp2, pp3, pp4, pp5;
    wire [63:0] acc1, acc2, acc3, acc4, acc5;

    reg [4:0] shift_count;

    // Booth Encoder
    booth_encoder BE (
        .y_bits({y[1], y[0], 1'b0}),
        .operation(operation)
    );

    // Partial Product Generators
    partial_product_generator PPG1 (.x(x), .operation(operation), .modulus(M1), .partial_product(pp1));
    partial_product_generator PPG2 (.x(x), .operation(operation), .modulus(M2), .partial_product(pp2));
    partial_product_generator PPG3 (.x(x), .operation(operation), .modulus(M3), .partial_product(pp3));
    partial_product_generator PPG4 (.x(x), .operation(operation), .modulus(M4), .partial_product(pp4));
    partial_product_generator PPG5 (.x(x), .operation(operation), .modulus(M5), .partial_product(pp5));

    // Modular Accumulators
    modular_accumulator MA1 (.clk(clk), .reset(reset), .partial_product(pp1), .modulus(M1), .shift_amount(shift_count), .accumulated_product(acc1));
    modular_accumulator MA2 (.clk(clk), .reset(reset), .partial_product(pp2), .modulus(M2), .shift_amount(shift_count), .accumulated_product(acc2));
    modular_accumulator MA3 (.clk(clk), .reset(reset), .partial_product(pp3), .modulus(M3), .shift_amount(shift_count), .accumulated_product(acc3));
    modular_accumulator MA4 (.clk(clk), .reset(reset), .partial_product(pp4), .modulus(M4), .shift_amount(shift_count), .accumulated_product(acc4));
    modular_accumulator MA5 (.clk(clk), .reset(reset), .partial_product(pp5), .modulus(M5), .shift_amount(shift_count), .accumulated_product(acc5));

    // RNS Reconstructor
    rns_reconstructor RECON (
        .prod1(acc1), .prod2(acc2), .prod3(acc3), .prod4(acc4), .prod5(acc5),
        .M1_partial(M1_partial), .M2_partial(M2_partial), .M3_partial(M3_partial), .M4_partial(M4_partial), .M5_partial(M5_partial),
        .M1_inv(M1_inv), .M2_inv(M2_inv), .M3_inv(M3_inv), .M4_inv(M4_inv), .M5_inv(M5_inv),
        .M(M), .result(out)
    );

    always @(posedge clk or posedge reset) begin
        if (reset)
            shift_count <= 0;
        else
            shift_count <= shift_count + 1;
    end
endmodule

module booth_encoder (
    input [2:0] y_bits,
    output reg [1:0] operation
);
    always @(*) begin
        case (y_bits)
            3'b000, 3'b111: operation = 2'b00; // No operation
            3'b001, 3'b010: operation = 2'b01; // Add x
            3'b011: operation = 2'b10;         // Add 2*x
            3'b100: operation = 2'b11;         // Subtract 2*x
            3'b101, 3'b110: operation = 2'b01; // Subtract x
            default: operation = 2'b00;
        endcase
    end
endmodule

module partial_product_generator (
    input [31:0] x,
    input [1:0] operation,
    input [63:0] modulus,
    output reg [63:0] partial_product
);
    wire [63:0] neg_x = (~x) + 1; // Two's complement

    always @(*) begin
        case (operation)
            2'b00: partial_product = 0;
            2'b01: partial_product = {{32{x[31]}}, x} % modulus;
            2'b10: partial_product = {{31{x[31]}}, x, 1'b0} % modulus;
            2'b11: partial_product = {{31{neg_x[31]}}, neg_x, 1'b0} % modulus;
            default: partial_product = 0;
        endcase
    end
endmodule

module modular_accumulator (
    input clk, reset,
    input [63:0] partial_product,
    input [63:0] modulus,
    input [4:0] shift_amount,
    output reg [63:0] accumulated_product
);
    reg [63:0] shifted_pp;

    always @(posedge clk or posedge reset) begin
        if (reset)
            accumulated_product <= 0;
        else begin
            shifted_pp = (partial_product << shift_amount) % modulus;
            accumulated_product = (accumulated_product + shifted_pp) % modulus;
        end
    end
endmodule

module rns_reconstructor (
    input [63:0] prod1, prod2, prod3, prod4, prod5,
    input [63:0] M1_partial, M2_partial, M3_partial, M4_partial, M5_partial,
    input [63:0] M1_inv, M2_inv, M3_inv, M4_inv, M5_inv,
    input [63:0] M,
    output [63:0] result
);
    wire [63:0] term1, term2, term3, term4, term5;

    assign term1 = (prod1 * M1_partial * M1_inv) % M;
    assign term2 = (prod2 * M2_partial * M2_inv) % M;
    assign term3 = (prod3 * M3_partial * M3_inv) % M;
    assign term4 = (prod4 * M4_partial * M4_inv) % M;
    assign term5 = (prod5 * M5_partial * M5_inv) % M;

    assign result = (term1 + term2 + term3 + term4 + term5) % M;
endmodule


