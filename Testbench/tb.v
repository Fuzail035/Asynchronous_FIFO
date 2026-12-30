`timescale 1ns/1ps

module fifo_tb;
parameter depth=16,datawidth=4;

reg wrclk,wren,wrrst,rdclk,rdrst,rden;
reg[datawidth-1:0]din;
wire full,empty;
wire[datawidth-1:0]dout;

integer i;
integer wrcnt=0,rdcnt=0;
integer wrcnt_before=0,rdcnt_before=0;

//instantiation
fifo_top #(
    .depth(depth),
    .datawidth(datawidth)
)dut (
     wrclk,wrrst,wren,rdclk,rdrst,rden,din, dout, full,empty
);

//clocks
initial begin
    wrclk=1'b0;
    forever #15 wrclk=~wrclk;
end

initial begin
    rdclk=1'b0;
    forever #25 rdclk=~rdclk;
end

//wrcnt and rdcnt are testbench counters (outside the FIFO) used to count how many writes and reads the FIFO actually accepted.
always@(posedge wrclk)begin
    if(wrrst && wren && !full)wrcnt=wrcnt+1;
end
always@(posedge rdclk)begin
    if(rdrst &&rden &&!empty)rdcnt=rdcnt+1;
end


//task for write
task write_data(input [datawidth-1:0]data);
begin
    @(negedge wrclk)
    while(full)@(negedge wrclk);
    wren=1'b1;
    din=data;

   @(negedge wrclk)
    wren=1'b0;
end
endtask

//task for read
task read_data;
begin 
    @(negedge rdclk)
    while(empty)@(negedge rdclk);
     rden=1'b1;
    @(negedge rdclk)
     rden=1'b0;
end
endtask

//initialisation
initial begin
    {wrrst,rdrst,wren,rden,din}=0;

    repeat(3)@(negedge wrclk)
         wrrst=1'b1;
    repeat(3)@(negedge rdclk)
        rdrst=1'b1;

    //1st state condition: reset state check
    repeat(3)@(negedge rdclk)
    if(empty!==1'b1 || full!==1'b0)begin
    $fatal(1,"fail empty=%b,full=%b",empty,full);
end
    $display("PASS: empty=1,full=0");

    //additional condition for safety: underflow check
     rdcnt_before=rdcnt; //store the previous cnt

     @(negedge rdclk)
     rden=1'b1;
     @(negedge rdclk)
     rden=1'b0;

     repeat(2)@(posedge rdclk) 
     if(empty!==1'b1 || rdcnt !==rdcnt_before)//empty!==1'b1 means empty flag is no longer 1 and second means rdcnt is no longer previous stored value, it has attepted to read when empty
     $fatal(1,"underflow occured rdcnt=%0d",rdcnt); //prints the exact incremented rdcnt value where underflow occured

    //2nd : first write after empty deasserts, so empty drops to zero after first write. as empty flag =1 indicating yes im empty,but if empty doesnt become 0 after 1st write,then fatal
     write_data(4'hA);
     wait(empty===1'b0); ///waiting bcz of latencies of flop. flag can arrive little late. 
     repeat(4)@(posedge rdclk) //because empty should be checked in read clk, so waiting for read clk.//testbench checked empty too early after the first write, before the clock-domain sync finished, so I gave it wait cycles on the right clock.
     if(empty!==1'b0) // if empty flag is not zero even after a write ,then fatal bcz after a write empty flag should've become 0 showing fifo is starting to accept and is no longer empty
     $fatal(1,"empty not deasserted even after first write");

     
    //fill the rem fifo to full

    for(i=1;i<depth;i=i+1)begin
       write_data(i[datawidth-1:0]);
    end
    wait(full===1'b1);
    repeat(2)@(posedge wrclk)
    if(wrcnt!==depth)
    $fatal(1, "FAIL: actual wrcnt=%0d expected wrcnt=%0d", wrcnt, depth);

    //additional safety: overflow check
     wrcnt_before=wrcnt;

     @(negedge wrclk)
     wren=1'b1;
     din=4'h1;
     @(negedge wrclk)
     wren=1'b0;

     repeat(2)@(posedge wrclk)begin
         if(full!==1'b1 || wrcnt!==wrcnt_before)
         $fatal(1,"overflow occured at wrcnt=%0d",wrcnt);
     end
   
     // 1st read after full

       read_data(); //doing read after full fifo
        wait(full===1'b0); // not using these waits after the 1st read/write was causing error in flags.
       repeat(4)@(posedge wrclk)begin //~ly earlier we checked empty on read clk,here full is checked on write clk
        if(full!==1'b0 ) //if fifo full flag doesnt become zero after first read, means fatal so terminate
        $fatal(1,"Full didnt deasserted even after a read ");
       end

    // 3. Drain remaining mem locn to EMPTY
        for (i = 1; i < depth; i = i + 1) begin
            read_data();
        end
        wait (empty === 1'b1);
        //once emptied,check if rdcnt (which was incrementing on every read) equals fifo depth value
        repeat(2)@(posedge rdclk)
        if(rdcnt!==depth)
        $fatal(1," FAIL: expected rdcnt=%0d, actual rdcnt=%0d",depth,rdcnt);
        $display("PASS: wrcnt=%0d rdcnt=%0d", wrcnt, rdcnt);
        $finish;
    end 

  initial begin
        #50000;
        $fatal(1, "FAIL: Timeout waiting for FULL/EMPTY");
    end

endmodule
