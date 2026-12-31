// Stop-and-Wait ARQ top level: sender <-> channel <-> receiver, plus timer.
// Literal widths (no parameters) so eSim NgVeri can parse the port list.
module arq_top (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        send_req,
    input  wire [7:0]  data_in,
    input  wire [3:0]  loss_rate,
    input  wire        force_drop_fwd,
    input  wire        force_drop_rev,
    output wire        busy,
    output wire        done,
    output wire [7:0]  data_out,
    output wire        data_valid,
    output wire [15:0] retx_count,
    // probe points for directed testbench drops
    output wire        tx_frame_valid,
    output wire        rx_ack_valid
);
    wire       s_frame_valid, s_frame_seq;
    wire [7:0] s_frame_data;
    wire       c_frame_valid, c_frame_seq;
    wire [7:0] c_frame_data;
    wire       r_ack_valid, r_ack_seq;
    wire       c_ack_valid, c_ack_seq;
    wire       t_start, t_stop, t_timeout;

    timer #(.TIMEOUT(10)) u_timer (
        .clk(clk), .rst_n(rst_n), .start(t_start), .stop(t_stop), .timeout(t_timeout));

    sender #(.DATA_W(8)) u_sender (
        .clk(clk), .rst_n(rst_n), .send_req(send_req), .data_in(data_in),
        .ack_valid(c_ack_valid), .ack_seq(c_ack_seq), .timeout(t_timeout),
        .frame_valid(s_frame_valid), .frame_seq(s_frame_seq), .frame_data(s_frame_data),
        .timer_start(t_start), .timer_stop(t_stop),
        .busy(busy), .done(done), .retx_count(retx_count));

    channel #(.DATA_W(8)) u_channel (
        .clk(clk), .rst_n(rst_n), .loss_rate(loss_rate),
        .force_drop_fwd(force_drop_fwd), .force_drop_rev(force_drop_rev),
        .fwd_valid_in(s_frame_valid), .fwd_seq_in(s_frame_seq), .fwd_data_in(s_frame_data),
        .fwd_valid_out(c_frame_valid), .fwd_seq_out(c_frame_seq), .fwd_data_out(c_frame_data),
        .rev_valid_in(r_ack_valid), .rev_seq_in(r_ack_seq),
        .rev_valid_out(c_ack_valid), .rev_seq_out(c_ack_seq));

    receiver #(.DATA_W(8)) u_receiver (
        .clk(clk), .rst_n(rst_n),
        .frame_valid(c_frame_valid), .frame_seq(c_frame_seq), .frame_data(c_frame_data),
        .data_out(data_out), .data_valid(data_valid),
        .ack_valid(r_ack_valid), .ack_seq(r_ack_seq));

    assign tx_frame_valid = s_frame_valid;
    assign rx_ack_valid   = r_ack_valid;
endmodule
