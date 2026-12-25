`timescale 1ns/1ps

module async_fifo_full_empty_TB;

    parameter DATA_WIDTH = 8;
    parameter DEPTH      = 8;

    reg wclk, rclk;
    reg wrst_n, rrst_n;
    reg w_en, r_en;
    reg [DATA_WIDTH-1:0] data_in;

    wire [DATA_WIDTH-1:0] data_out;
    wire full, empty;

    integer i;

    async_fifo #(
        .depth(DEPTH),
        .datawidth(DATA_WIDTH)
    ) dut (
        .wclk(wclk),
        .wrst(wrst_n),
        .rclk(rclk),
        .rrst(rrst_n),
        .wen(w_en),
        .ren(r_en),
        .din(data_in),
        .dout(data_out),
        .full(full),
        .empty(empty)
    );

    // Independent clocks: wclk = 20 ns, rclk = 70 ns
    initial begin
        wclk = 0;
        forever #10 wclk = ~wclk;
    end

    initial begin
        rclk = 0;
        forever #35 rclk = ~rclk;
    end

    task write_word(input [DATA_WIDTH-1:0] d);
        begin
            @(negedge wclk);
            while (full) @(negedge wclk);
            w_en    = 1'b1;
            data_in = d;
            @(negedge wclk);
            w_en    = 1'b0;
        end
    endtask

    task read_word;
        begin
            @(negedge rclk);
            while (empty) @(negedge rclk);
            r_en = 1'b1;
            @(negedge rclk);
            r_en = 1'b0;
        end
    endtask

    initial begin
        wrst_n  = 1'b0;
        rrst_n  = 1'b0;
        w_en    = 1'b0;
        r_en    = 1'b0;
        data_in = {DATA_WIDTH{1'b0}};

        repeat (4) @(negedge wclk);
        wrst_n = 1'b1;
        repeat (4) @(negedge rclk);
        rrst_n = 1'b1;

        // 1. Reset / initial empty check
        repeat (3) @(negedge rclk);
        if (empty !== 1'b1 || full !== 1'b0) begin
            $fatal(1, "FAIL: Initial flags empty=%b full=%b", empty, full);
        end
        $display("PASS: Initial EMPTY=1, FULL=0");

        // 2. Fill to FULL
        for (i = 0; i < DEPTH; i = i + 1) begin
            write_word(8'h10 + i[7:0]);
        end
        wait (full === 1'b1);
        $display("PASS: FULL asserted after %0d writes", DEPTH);

        // 3. Drain to EMPTY
        for (i = 0; i < DEPTH; i = i + 1) begin
            read_word();
        end
        wait (empty === 1'b1);
        $display("PASS: EMPTY asserted after %0d reads", DEPTH);

        $finish;
    end

    initial begin
        #50000;
        $fatal(1, "FAIL: Timeout waiting for FULL/EMPTY");
    end

endmodule