module mult(
input [63:0] multiplicand,multiplier,
output [127:0] product
);
reg [27:0] old_product;
wire [63:0] m1out,m2out,sum,carry,sum2,carry2;
initial begin old_product=0;
end
genvar i;
generate 
for(i=0;i<64;i=i+2)begin
mux1 m1(multiplier[i],multiplicand,m1out);
mux2 m2(multiplier[i+1],multiplicand,m2out);
csa c1(old_product[63:0],m1out,m2out,sum,carry);
csa c2(old_product[127:64],sum,carry,sum2,carry2);
end
endgenerate
cla c3(old_product[63:0], old_product[127:64]<<1, product[63:0], product[127:64]);

endmodule
/***/
module mux1(
input a,
input [63:0]b,
output reg [63:0]y
);
always @(*) begin
case (a)
0: y<=0;
1: y<=b;
endcase
end
endmodule
/***/
module mux2(
input a,
input [63:0]b,
output reg [63:0]y
);
always @(*) begin
case (a)
0: y<=0;
1: y<=b+b;
endcase
end
endmodule
/***/
module csa(
    input [63:0] A,       // First 64-bit input
    input [63:0] B,       // Second 64-bit input
    input [63:0] Cin,     // Carry input (can be all zeros if not used)
    output [63:0] Sum,    // Sum output
    output [63:0] Cout    // Carry output
);

    // Generate Sum and Carry for each bit position
    genvar i;
    generate
        for (i = 0; i < 64; i = i + 1) begin : csa_gen
            assign Sum[i] = A[i] ^ B[i] ^ Cin[i];           // Sum bit for each position
            assign Cout[i] = (A[i] & B[i]) | (B[i] & Cin[i]) | (Cin[i] & A[i]);  // Carry bit for each position
        end
    endgenerate

endmodule

/***/
module cla (
input [63:0] a,b,
output  [63:0] sum, carry
);
assign {carry,sum}=a+b;
endmodule

