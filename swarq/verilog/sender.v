// Stop-and-Wait sender: send one frame, wait for matching ACK, retransmit on timeout.
module sender #(parameter DATA_W = 8) (
    input  wire              clk,
    input  wire              rst_n,
    input  wire              send_req,     // pulse: send data_in
    input  wire [DATA_W-1:0] data_in,
    input  wire              ack_valid,
    input  wire              ack_seq,
    input  wire              timeout,
    output wire              frame_valid,  // 1-cycle pulse per (re)transmission
    output wire              frame_seq,
    output wire [DATA_W-1:0] frame_data,
    output wire              timer_start,
    output wire              timer_stop,
    output wire              busy,
    output reg               done,         // 1-cycle pulse: frame acknowledged
    output reg  [15:0]       retx_count
);
    localparam IDLE = 2'd0, SEND = 2'd1, WAIT = 2'd2;

    reg [1:0]        state;
    reg              seq;
    reg [DATA_W-1:0] data_reg;

    wire ack_ok = ack_valid && (ack_seq == seq);

    assign frame_valid = (state == SEND);
    assign frame_seq   = seq;
    assign frame_data  = data_reg;
    assign timer_start = (state == SEND);
    assign timer_stop  = (state == WAIT) && ack_ok;
    assign busy        = (state != IDLE);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state      <= IDLE;
            seq        <= 1'b0;
            data_reg   <= {DATA_W{1'b0}};
            done       <= 1'b0;
            retx_count <= 16'd0;
        end else begin
            done <= 1'b0;
            case (state)
                IDLE: if (send_req) begin
                    data_reg <= data_in;
                    state    <= SEND;
                end
                SEND: state <= WAIT;
                WAIT: begin
                    if (ack_ok) begin          // ACK wins over a same-cycle timeout
                        seq   <= ~seq;
                        done  <= 1'b1;
                        state <= IDLE;
                    end else if (timeout) begin
                        retx_count <= retx_count + 16'd1;
                        state      <= SEND;
                    end                          // wrong-seq ACKs are ignored
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
