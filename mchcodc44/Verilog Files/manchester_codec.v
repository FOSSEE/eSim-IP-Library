`timescale 1ns / 1ps

//-------------------------------------------------------------
// Module: manchester_encoder
// Description: Encodes a binary data stream into a Manchester 
//              encoded signal. 
//              IEEE 802.3 Standard:
//              Logic 1 = 0 to 1 transition in mid-bit
//              Logic 0 = 1 to 0 transition in mid-bit
//-------------------------------------------------------------
module manchester_encoder(
    input wire clk,       // System clock (16x the baud rate)
    input wire rst_n,     // Active low reset
    input wire data_in,   // Data bit to encode
    input wire valid_in,  // Enable signal for encoding
    output reg m_out,     // Manchester encoded output
    output reg tx_req     // Request for next data bit (pulses high)
);

    reg [3:0] counter;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            counter <= 4'd0;
            m_out <= 1'b0; 
            tx_req <= 1'b0;
        end else begin
            if (valid_in || counter != 0) begin
                counter <= counter + 1'b1;
                
                // First half of bit period (ticks 0 to 7)
                if (counter < 8) begin
                    m_out <= ~data_in; 
                end 
                // Second half of bit period (ticks 8 to 15)
                else begin
                    m_out <= data_in;
                end
                
                // Pulse tx_req right before the end of the bit period
                // to fetch the next bit for seamless transmission
                if (counter == 4'd14) begin
                    tx_req <= 1'b1;
                end else begin
                    tx_req <= 1'b0;
                end
            end else begin
                m_out <= 1'b0; // Idle state
                tx_req <= 1'b0;
            end
        end
    end
endmodule

//-------------------------------------------------------------
// Module: manchester_decoder
// Description: Decodes a Manchester encoded signal back into
//              binary data. Uses 16x oversampling to recover
//              the clock and data.
//-------------------------------------------------------------
module manchester_decoder(
    input wire clk,       // System clock (16x the baud rate)
    input wire rst_n,     // Active low reset
    input wire m_in,      // Manchester encoded input
    output reg data_out,  // Decoded data bit
    output reg data_valid // High for 1 clock cycle when data_out is valid
);

    // 2-stage synchronizer for asynchronous input
    reg [1:0] sync_reg;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) sync_reg <= 2'b00;
        else sync_reg <= {sync_reg[0], m_in}; 
    end
    
    wire edge_det = sync_reg[1] ^ sync_reg[0]; // Detect any transition
    
    reg [3:0] counter;
    reg active;
    reg [5:0] timeout_ctr;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            counter <= 4'd0;
            data_out <= 1'b0;
            data_valid <= 1'b0;
            active <= 1'b0;
            timeout_ctr <= 6'd0;
        end else begin
            data_valid <= 1'b0; // Default pulse low
            
            // Timeout logic to detect end of transmission
            if (edge_det) begin
                timeout_ctr <= 6'd0;
            end else if (active) begin
                if (timeout_ctr < 6'd32)
                    timeout_ctr <= timeout_ctr + 1'b1;
            end else begin
                timeout_ctr <= 6'd0;
            end

            if (timeout_ctr == 6'd32) begin
                active <= 1'b0; // Go back to idle if no edges for 2 bit periods
            end
            
            if (!active) begin
                // A transmission should start with a '1' preamble bit.
                // The first edge of a '1' from an idle '0' is the mid-bit 0->1 transition.
                if (edge_det) begin
                    counter <= 4'd8; 
                    active <= 1'b1;
                end
            end else begin
                counter <= counter + 1'b1;
                
                // Resynchronize counter on mid-bit transitions to correct clock drift.
                // Mid-bit transitions happen when counter is around 8.
                if (edge_det) begin
                    if (counter >= 4'd6 && counter <= 4'd10) begin
                        counter <= 4'd8; 
                    end
                end
                
                // Sample the data in the middle of the second half of the bit period (tick 12)
                if (counter == 4'd12) begin
                    data_out <= sync_reg[1];
                    data_valid <= 1'b1;
                end
            end
        end
    end
endmodule
