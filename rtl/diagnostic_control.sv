// Phase sequencer for the can_term locally powered analog sampler. A target is
// labelled only after two resolved measurements on distinct dominant runs.
module can_term(
    input wire clk, up, frame_start, data_field, dom, raw_dominant, strong_pin, full,
    input wire qp, qm,
    output wire arm, track, step9, step11, evaluate, load,
    output wire [1:0] marks, classification
);
    localparam [2:0] IDLE=0, TRACK=1, BREAK=2, SETTLE=3, EVALUATE=4, RECOVER=5;
    reg [2:0] state;
    reg [1:0] ticks, seen;
    reg d9, d11, previous_weak;
    wire qualified = up && data_field && dom && raw_dominant && !full;
    wire weak_now = qualified && !strong_pin;
    assign arm = qualified && (state==TRACK || state==BREAK || state==SETTLE || state==EVALUATE);
    assign track = arm && state==TRACK;
    assign load = arm && (state==SETTLE || state==EVALUATE);
    assign step9 = load && !seen[0];
    assign step11 = load && seen[0];
    assign evaluate = arm && state==EVALUATE;
    assign marks = seen;
    assign classification = seen!=2'b11 ? 2'd0 :
                            !d9 && !d11 ? 2'd1 :
                             d9 &&  d11 ? 2'd2 :
                             d9 && !d11 ? 2'd3 : 2'd0;

    always @(posedge clk or negedge up) begin
        if (!up) begin
            state<=IDLE; ticks<=0; seen<=0; d9<=0; d11<=0; previous_weak<=0;
        end else if (frame_start || full) begin
            state<=IDLE; ticks<=0; seen<=0; d9<=0; d11<=0; previous_weak<=0;
        end else begin
            previous_weak<=weak_now;
            if (!qualified) begin
                state<=IDLE; ticks<=0;
            end else case (state)
                IDLE: if (weak_now && previous_weak && seen!=2'b11) begin state<=TRACK; ticks<=0; end
                TRACK: if (ticks==2) begin state<=BREAK; ticks<=0; end
                       else ticks<=ticks+1'b1;
                BREAK: begin state<=SETTLE; ticks<=0; end
                SETTLE: if (ticks==1) begin state<=EVALUATE; ticks<=0; end
                        else ticks<=ticks+1'b1;
                EVALUATE: begin
                    if (qp ^ qm) begin
                        if (!seen[0]) begin seen[0]<=1; d9<=qp; end
                        else begin seen[1]<=1; d11<=qp; end
                    end
                    state<=RECOVER;
                end
                RECOVER: state<=RECOVER;
                default: state<=IDLE;
            endcase
        end
    end
endmodule
