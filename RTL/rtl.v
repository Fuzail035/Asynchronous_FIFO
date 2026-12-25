`timescale 1ns / 1ps
  
 //write pointer handler
 module wrptr_handler#(parameter ptrwidth=3) (
 input wrclk,wrrst,wren,
 input [ptrwidth:0]g_rdptr_sync,output reg [ptrwidth:0]bwrptr,gwrptr,output reg full
 );
 
 wire [ptrwidth:0]bwrptr_next,gwrptr_next;
 wire wfull;
 
 assign bwrptr_next=bwrptr+(wren & !full);
 assign gwrptr_next=(bwrptr_next>>1)^bwrptr_next;
 
/*incrementing pointer on every write clock tick*/
always@(posedge wrclk or negedge wrrst)begin
if(!wrrst)begin
bwrptr<=0;
gwrptr<=0;
end
else begin
bwrptr<=bwrptr_next;
gwrptr<=gwrptr_next;
end
end

 /* once ptr keeps on incrementing then check full condition check,local wr ptr wtih ~sync read 2msbs*/
 assign wfull=(gwrptr_next=={~g_rdptr_sync[ptrwidth:ptrwidth-1],g_rdptr_sync[ptrwidth-2:0]});
 always@(posedge wrclk or negedge wrrst)begin
 if(!wrrst)full<=0;
 else full<=wfull;
 end
 endmodule
 
 //read pointer handler
 module rdptr_handler#(parameter ptrwidth=3)(
 input rdclk,rdrst,rden,input[ptrwidth:0]g_wrptr_sync,
 output reg[ptrwidth:0]brdptr,grdptr, output reg empty);
 
 wire[ptrwidth:0]brdptr_next,grdptr_next;
 wire rempty;
 
 /*defining next ptr*/
assign  brdptr_next=brdptr+(rden &!empty);
assign grdptr_next=(brdptr_next>>1 )^brdptr_next;

/*incrementing rd ptr every clock across depth*/
 always@(posedge rdclk or negedge rdrst)begin
 if(!rdrst)begin
 brdptr<=0;
 grdptr<=0;
 end
 else begin
 brdptr<=brdptr_next;
 grdptr<=grdptr_next;
 end
 end
 
 /*kept incrementing now check if it has reached end*/
assign rempty=(g_wrptr_sync==grdptr_next);
always@(posedge rdclk or negedge rdrst)begin
if(!rdrst)empty<=1;
else empty <=rempty;
end

endmodule

//done with read and write interface, now making cdc 2ff synchroniser
module cdc_2ff_sync#(parameter width=3)//took width=ptrwidth as need to match when taking function call
(input clk,rst,input [width:0]din, output reg [width:0]dout);

reg[width:0]q0;
always@(posedge clk or negedge rst)begin
if(!rst)begin
dout<=0;
q0<=0;
end
else begin
q0<=din;
dout<=q0;
end
end
endmodule

//till now we've designed the 2ff cdc synchronisers, read and write pointer handler blocks. Now we'll be needing fifo memory

module fifo_memo#(parameter datawidth=3,ptrwidth=3,depth=8)
( input wen,wclk,input[ptrwidth:0]bwrptr,input[datawidth-1:0]din, input full,
input rden,rdclk, input[ptrwidth:0]brdptr,input empty,
output [datawidth-1:0]dout
);
/*fifo mem, like 32x8 had 32 mem locations (or depth 32) and 8 bits in each location, also last wala pahle ayega*/
reg[datawidth-1:0]fifo_mem[0:depth-1];

/*sync write op*/
always@(posedge wclk)begin
if(wen & !full) fifo_mem[bwrptr[ptrwidth-1:0]]<=din;
end
/*async read op*/
assign dout=fifo_mem[brdptr[ptrwidth-1:0]];
    
endmodule


//now defining top module

module async_fifo#(parameter depth=8,datawidth=8)(
  input wclk, wrst,
  input rclk, rrst,
  input wen, ren,
  input [datawidth-1:0] din,
  output  [datawidth-1:0] dout,
  output  full, empty
);

parameter ptrwidth=$clog2(depth);
wire[ptrwidth:0]g_wrptr_sync,g_rdptr_sync;
wire[ptrwidth:0]bwrptr,brdptr;
wire[ptrwidth:0]gwrptr,grdptr;



//synchronisng pointers by calling them kindof function call
cdc_2ff_sync#(ptrwidth) sync_write(rclk,rrst,gwrptr,g_wrptr_sync); //sync_write is just kind of dut name
cdc_2ff_sync#(ptrwidth) sync_read(wclk,wrst,grdptr,g_rdptr_sync); 

wrptr_handler#(ptrwidth) write(wclk,wrst,wen,g_rdptr_sync,bwrptr,gwrptr,full);
rdptr_handler#(ptrwidth) read(rclk,rrst,ren,g_wrptr_sync,brdptr,grdptr,empty);

fifo_memo#(datawidth,ptrwidth,depth) fifom(wen,wclk,bwrptr,din,full,ren,rclk,brdptr,empty,dout);
endmodule