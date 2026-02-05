module rns_multiplier (
    input clk, reset,
    input [31:0] x, y,
    output reg [63:0] out
);

    // Define RNS moduli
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

    reg [2:0] c = 0;
    reg [63:0] pp1 = 0, pp2 = 0, pp3 = 0, pp4 = 0, pp5 = 0;     // Partial products in RNS
    reg [63:0] spp1 = 0, spp2 = 0, spp3 = 0, spp4 = 0, spp5 = 0;  // Shifted partial products in RNS
    reg [63:0] prod1 = 0, prod2 = 0, prod3 = 0, prod4 = 0, prod5 = 0; // Accumulated products in RNS
    reg [31:0] i = 0, j = 0;
    reg flag = 0;
    wire [31:0] inv_x;
    reg [63:0] term1, term2, term3, term4, term5;

    // Two's complement for negative numbers
    assign inv_x = (~x) + 1'b1;

    // RNS addition for two numbers (residue and modulus as inputs)
    function [63:0] rns_add;
        input [63:0] a, b;
        input integer m;
        begin
            rns_add = (a + b) % m;
        end
    endfunction

    always @(posedge clk) begin
        if (reset) begin
            out = 0;
            c = 0;
            pp1 = 0; pp2 = 0; pp3 = 0; pp4 = 0; pp5 = 0;
            flag = 0;
            spp1 = 0; spp2 = 0; spp3 = 0; spp4 = 0; spp5 = 0;
            i = 0;
            j = 0;
            prod1 = 0; prod2 = 0; prod3 = 0; prod4 = 0; prod5 = 0;
        end else begin
            if (!flag)
                c = {y[1], y[0], 1'b0};
            flag = 1;

            case (c)
                // Cases for 3'b000 and 3'b111 (No operation, just shift)
                3'b000, 3'b111: begin
                    if (i < 16) begin
                        i = i + 1;
                        c = {y[2*i+1], y[2*i], y[2*i-1]};
                    end else
                        c = 3'bxxx;
                end

                // Cases for 3'b001 and 3'b010 (Add x)
                3'b001, 3'b010: begin
                    if (i < 16) begin
                        i = i + 1;
                        c = {y[2*i+1], y[2*i], y[2*i-1]};
                        pp1 = {{32{x[31]}}, x} % M1;
                        pp2 = {{32{x[31]}}, x} % M2;
                        pp3 = {{32{x[31]}}, x} % M3;
			pp4 = {{32{x[31]}}, x} % M4;
			pp5 = {{32{x[31]}}, x} % M5;

                        if (i == 1'b1) begin
                            prod1 = pp1;
                            prod2 = pp2;
                            prod3 = pp3;
			    prod4 = pp4;
			    prod5 = pp5;
                        end else begin
                            j = i - 1;
                            j = j << 1;

                            spp1 = (pp1 << j) % M1;
                            spp2 = (pp2 << j) % M2;
                            spp3 = (pp3 << j) % M3;
			    spp4 = (pp4 << j) % M4;
                            spp5 = (pp5 << j) % M5;	
                            prod1 = rns_add(prod1, spp1, M1);
                            prod2 = rns_add(prod2, spp2, M2);
                            prod3 = rns_add(prod3, spp3, M3);
                            prod4 = rns_add(prod4, spp4, M4);
                            prod5 = rns_add(prod5, spp5, M5);
                        end
                    end else
                        c = 3'bxxx;
                end

                // Case for 3'b011 (Add 2 * x)
                3'b011: begin
                    if (i < 16) begin
                        i = i + 1;
                        c = {y[2*i+1], y[2*i], y[2*i-1]};
                        pp1 = ({{31{x[31]}}, x, 1'b0}) % M1;
                        pp2 = ({{31{x[31]}}, x, 1'b0}) % M2;
                        pp3 = ({{31{x[31]}}, x, 1'b0}) % M3;
                        pp4 = ({{31{x[31]}}, x, 1'b0}) % M4;
                        pp5 = ({{31{x[31]}}, x, 1'b0}) % M5;

                        if (i == 1'b1) begin
                            prod1 = pp1;
                            prod2 = pp2;
                            prod3 = pp3;
                            prod4 = pp4;
                            prod5 = pp5;
                        end else begin
                            j = i - 1;
                            j = j << 1;

                            spp1 = (pp1 << j) % M1;
                            spp2 = (pp2 << j) % M2;
                            spp3 = (pp3 << j) % M3;
                            spp4 = (pp4 << j) % M4;
                            spp5 = (pp5 << j) % M5;

                            prod1 = rns_add(prod1, spp1, M1);
                            prod2 = rns_add(prod2, spp2, M2);
                            prod3 = rns_add(prod3, spp3, M3);
                            prod4 = rns_add(prod4, spp4, M4);
                            prod5 = rns_add(prod5, spp5, M5);
                        end
                    end else
                        c = 3'bxxx;
                end
		endcase
	
	end	
 	term1 = (prod1 * M1_partial * M1_inverse) % M;
        term2 = (prod2 * M2_partial * M2_inverse) % M;
        term3 = (prod3 * M3_partial * M3_inverse) % M;
        term4 = (prod4 * M4_partial * M4_inverse) % M;
        term5 = (prod5 * M5_partial * M5_inverse) % M;

        // Sum terms and take modulo M to get the final result
        out = (term1+term2+term3+term4+term5) % M;
    end

endmodule
