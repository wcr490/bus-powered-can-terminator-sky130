// Listen-only Classical CAN monitor. All timing is recovered from sampled pins
// and the local 4.2--4.4 MHz clock. No decoded bus fields enter this module.
module terminal_backend_canterm(
    input wire clk, reset_n, power_valid, frontend_ready, timebase_ok,
    input wire [1:0] sample_class, input wire strong_pin,
    input wire cs_n, sclk, input wire long_window, short_read,
    input wire [1:0] energy_class, evidence_source, output wire sample_sof,
    input wire raw_dominant, source_full, sense_qp, sense_qm,
    output wire diag_arm, diag_track, diag_step9, diag_step11, diag_eval, diag_load,
    output wire [1:0] diag_marks, diag_class,
    output wire read_ready, drive_miso, serial_data, output wire miso,
    output wire frame_valid, output reg commit_pulse, output reg snapshot_valid,
    output wire [7:0] frame_dominants, frame_weak, output wire [63:0] frame_data,
    output wire [3:0] frame_dlc
);
    wire up = reset_n & power_valid & frontend_ready & timebase_ok;
    wire dom = sample_class[1];
    wire bus_bit = !dom;
    reg last_dom;
    reg [5:0] phase;
    wire edge_seen = dom != last_dom;
    wire sample_bit = !edge_seen && phase >= 10 && phase < 20;
    always @(posedge clk or negedge up) begin
        if (!up) begin phase <= 0; last_dom <= 0; end
        else begin
            last_dom <= dom;
            if (edge_seen) phase <= 0;
            else if (phase >= 33) phase <= phase - 33;
            else phase <= phase + 10;
        end
    end

    localparam [3:0] IDLE=0, BODY=1, FINAL_STUFF=2, CRC_DELIM=3,
                     ACK=4, ACK_DELIM=5, EOF_BITS=6, SEEK_IDLE=7;
    reg [3:0] state;
    reg [3:0] quiet_bits;
    reg [2:0] run_length, eof_count;
    reg last_wire, rtr;
    reg [6:0] count, data_end;
    reg [14:0] crc;
    reg [10:0] identifier;
    reg [3:0] dlc;
    reg [63:0] data;
    reg [7:0] dominants, weak_bits;
    wire [14:0] next_crc = {crc[13:0],1'b0} ^
                            ((crc[14] ^ bus_bit) ? 15'h4599 : 15'd0);
    wire [2:0] next_run = bus_bit == last_wire ? run_length + 1'b1 : 3'd1;
    wire [3:0] next_dlc = {dlc[2:0],bus_bit};
    wire target_eof = state==EOF_BITS && eof_count==6 && bus_bit &&
                      identifier==11'h181 && !rtr;
    assign frame_valid = up && sample_bit && target_eof;
    assign frame_data=data;
    assign frame_dlc=dlc;
    assign frame_dominants=dominants;
    assign frame_weak=weak_bits;
    wire bit_clock;
    terminal_clock_gate_l0 g_bit(clk,up,sample_bit,bit_clock);
    always @(posedge bit_clock or negedge up) begin
        if (!up) begin
            state<=SEEK_IDLE; quiet_bits<=0; eof_count<=0; run_length<=0;
            last_wire<=1; rtr<=0; count<=0; data_end<=0; crc<=0;
            identifier<=0; dlc<=0; dominants<=0; weak_bits<=0;
        end else begin
            if (state==SEEK_IDLE) begin
                if (!bus_bit) quiet_bits<=0;
                else if (quiet_bits==10) state<=IDLE;
                else quiet_bits<=quiet_bits+1'b1;
            end else if (state==IDLE) begin
                if (dom) begin
                    state<=BODY; count<=1; crc<=0; run_length<=1; last_wire<=0;
                    identifier<=0; dlc<=0; rtr<=0; data_end<=0;
                    dominants<=1; weak_bits<=!strong_pin;
                end
            end else begin
                quiet_bits<=0;
                if (dom) begin
                    dominants<=dominants+1'b1;
                    if (!strong_pin) weak_bits<=weak_bits+1'b1;
                end
                case (state)
                  BODY, FINAL_STUFF: begin
                    last_wire<=bus_bit;
                    if (run_length==5) begin
                        run_length<=1;
                        if (bus_bit==last_wire) state<=SEEK_IDLE;
                        else if (state==FINAL_STUFF) state<=CRC_DELIM;
                    end else begin
                        run_length<=next_run; crc<=next_crc; count<=count+1'b1;
                        if (count<=11) identifier<={identifier[9:0],bus_bit};
                        if (count==12) rtr<=bus_bit;
                        if ((count==13 || count==14) && bus_bit) state<=SEEK_IDLE;
                        if (count>=15 && count<=18) dlc<=next_dlc;
                        if (count==18) begin
                            if (next_dlc>8) state<=SEEK_IDLE;
                            data_end<=7'd19+(rtr?7'd0:{next_dlc,3'b000});
                        end
                        if (count>=19 && count==data_end+14) begin
                            if (next_crc!=0) state<=SEEK_IDLE;
                            else state<=next_run==5 ? FINAL_STUFF : CRC_DELIM;
                        end
                    end
                  end
                  CRC_DELIM: state<=bus_bit ? ACK : SEEK_IDLE;
                  ACK: state<=dom ? ACK_DELIM : SEEK_IDLE;
                  ACK_DELIM: begin state<=bus_bit ? EOF_BITS : SEEK_IDLE; eof_count<=0; end
                  EOF_BITS: begin
                      if (!bus_bit) state<=SEEK_IDLE;
                      else if (eof_count==6) state<=IDLE;
                      else eof_count<=eof_count+1'b1;
                  end
                  default: state<=SEEK_IDLE;
                endcase
            end
        end
    end
    // Gate the 64-bit input bank. Reset it at SOF to right-align short payloads.
    wire clear_payload = state==IDLE && dom;
    assign sample_sof=up && sample_bit && clear_payload;
    wire diagnostic_data = state==BODY && identifier==11'h181 && !rtr && count>=19 && count<data_end;
    can_term diagnostic(clk, up, sample_sof, diagnostic_data, dom, raw_dominant,
        strong_pin, source_full, sense_qp, sense_qm, diag_arm, diag_track, diag_step9, diag_step11,
        diag_eval, diag_load, diag_marks, diag_class);
    wire shift_payload = state==BODY && run_length!=5 && count>=19 && count<data_end;
    wire payload_clock;
    terminal_clock_gate_l0 g_payload(clk,up,sample_bit && (clear_payload||shift_payload),payload_clock);
    always @(posedge payload_clock or negedge up)
        if (!up) data<=0;
        else if (clear_payload) data<=0;
        else data<={data[62:0],bus_bit};

    reg [15:0] sequence_number;
    reg [18:0] dwell;
    wire dwell_ok = !long_window || dwell==440000;
    always @(posedge clk or negedge up)
        if (!up) dwell<=0;
        else if (long_window && dwell!=440000) dwell<=dwell+1'b1;
    reg cs_meta, cs_sync;
    reg [9:0] bit_index;
    // An incomplete transaction never consumes a snapshot. CS release discards
    // an attempted read; loss of power clears both banks immediately.
    reg transaction_seen;
    reg [15:0] age;
    wire available = snapshot_valid && age!=16'hffff;
    wire accept = frame_valid && !snapshot_valid && cs_n && cs_sync && dwell_ok;
    always @(posedge clk or negedge up) begin
        if (!up) begin
            cs_meta<=1; cs_sync<=1; sequence_number<=0; snapshot_valid<=0;
            transaction_seen<=0; commit_pulse<=0; age<=0;
        end else begin
            cs_meta<=cs_n; cs_sync<=cs_meta; commit_pulse<=accept;
            if (!cs_sync) transaction_seen<=1;
            if (accept) begin
                sequence_number<=sequence_number+1'b1; age<=0; snapshot_valid<=1;
            end else if (snapshot_valid) begin
                if (&age || (transaction_seen && cs_sync)) snapshot_valid<=0;
                else age<=age+1'b1;
            end
            if (cs_sync && transaction_seen) transaction_seen<=0;
        end
    end
    // Same 512-bit size and 60-byte CRC-covered prefix as the original reader.
    // 4-byte header, 2-byte epoch-local sequence, 2-byte ID, DLC, dominant and
    // weak counts, validity byte, and 8-byte big-endian right-aligned payload.
    wire [479:0] message = {32'hce710440,sequence_number+16'd1,16'h0181,
                            4'b0,dlc,dominants,weak_bits,{&diag_marks,diag_class,evidence_source,energy_class,1'b1},data,320'b0};
    function automatic [15:0] report_crc(input [479:0] m);
        integer i; reg [15:0] c;
        begin
            c=16'hffff;
            for (i=479;i>=0;i=i-1)
                c={c[14:0],1'b0} ^ ((c[15]^m[i]) ? 16'h1021 : 16'd0);
            report_crc=c;
        end
    endfunction
    wire publish_clock;
    reg [511:0] snapshot;
    terminal_clock_gate_l0 g_publish(clk,up,accept,publish_clock);
    always @(posedge publish_clock or negedge up)
        if (!up) snapshot<=0;
        else snapshot<={message,16'b0,report_crc(message)};
    assign read_ready=up && available && (cs_n || !cs_sync);
    // The short wire format omits exactly 42 known zero bytes.
    // Both formats share the snapshot, status, sequence and CRC of the canonical image.
    wire [9:0] wire_bits = short_read ? 10'd176 : 10'd512;
    wire [8:0] canonical_index = short_read && bit_index>=160 ? bit_index[8:0]+9'd336 : bit_index[8:0];
    assign drive_miso=up && available && !cs_n && !cs_sync && bit_index<wire_bits;
    assign serial_data=snapshot[511-canonical_index];
    assign miso=drive_miso ? serial_data : 1'bz;
    always @(posedge sclk or negedge up or posedge cs_n)
        if (!up) bit_index<=0;
        else if (cs_n) bit_index<=0;
        else if (read_ready && bit_index<=wire_bits) bit_index<=bit_index+1'b1;
endmodule
