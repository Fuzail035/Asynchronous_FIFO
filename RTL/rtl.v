`timescale 1ns / 1ps

//write interface
module wr_ptr_handler#(parameter ptrwidth=3)(input wrclk,wrrst,wren, input[ptrwidth:0]grrdptr_sync, output reg[ptrwidth:0]bwrptr,gwrptr, output reg full);
wire[ptrwidth:0]bwrptr_next,grwr_next; //local write pointer
wire wfull;

//next ptr
assign bwrptr_next=bwrptr+(wren & !full);
assign grwr_next= (bwrptr_next>>1)^bwrptr_next; 

//increment ptr with clock
always@(posedge wrclk or negedge wrrst)begin
  if(!wrrst)begin
    bwrptr<=0;
    gwrptr<=0;
  end
  else begin
    bwrptr<=bwrptr_next;
    gwrptr<=grwr_next;
  end
end

//once ptr travelling across depth of fifo and has reached end of buffer ,check for full condition
assign wfull= (grwr_next == { ~grrdptr_sync[ptrwidth:ptrwidth-1],grrdptr_sync[ptrwidth-2:0]}); //comparing localised grey next pointer with sync rd ptr, 2msbs toggled and rest same means full
always@(posedge wrclk or negedge wrrst)begin
    if(!wrrst)begin
        full<=0;
    end
    else  begin
    full<=wfull;
end
end
endmodule

//now same way creating rd ptr handler
module rd_ptr_handler#(parameter ptrwidth=3)(
    input rdclk,rdrst,rden,input [ptrwidth:0]gwrptr_sync, output reg[ptrwidth:0]brdptr,grdptr, output reg empty
);
wire[ptrwidth:0]brdptr_next,grdptr_next; //local read ptr 
wire rempty;

//next ptr
assign brdptr_next=brdptr+(rden & !empty);
assign grdptr_next=(brdptr_next>>1)^brdptr_next;

//incrementing ptr with each clock tick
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

//now once ptr reaches end of buffer,check for empty condition
assign rempty= (grdptr_next == gwrptr_sync);
always@(posedge rdclk or negedge rdrst)begin
    if(!rdrst)begin
       empty<=1; //  empty<=0; An empty FIFO must assert empty = 1 on reset so readers cannot pop uninitialized data.
    end
    else begin
        empty<=rempty;
    end
end
endmodule

//now making cdc2ff synchroniser
module cdc2ff #(parameter pntrwidth=3)(
    input ffclk,ffrst,input [pntrwidth:0]unsync_ptr, output reg[pntrwidth:0]sync_ptr 
);
reg [pntrwidth:0]q0;

always@(posedge ffclk or negedge ffrst)begin
  if(!ffrst)begin
    q0<=0;
    sync_ptr<=0;
  end
  else begin
    q0<=unsync_ptr;
    sync_ptr<=q0;
  end
end
endmodule
//done with ff sync, write and read interface
// now time for fifo memory

module fifo_memory#(parameter depth=8,datawidth=3,ptr_width=3)(
input wrclk,wrrst,wren,rdclk,rdrst,rden,empty,full,input[datawidth-1:0]din, input [ptr_width:0]bwrptr,brdptr,output[datawidth-1:0]dout
);

reg[datawidth-1:0]fifo_mem[0:depth-1];
integer i;
//sync write operation
always@(posedge wrclk or negedge wrrst) begin
    if(!wrrst) begin
       for(i=0;i<depth;i=i+1)begin
        fifo_mem[i]<=0;
       end
    end
    else if(wren &&!full)begin
        fifo_mem[bwrptr[ptr_width-1:0]]<=din;
    end 
end
    //async read operation
   assign dout=fifo_mem[brdptr[ptr_width-1:0]];
endmodule

//connecting everything using a top module
module fifo_top #(
    parameter depth=8,datawidth=3)(
    input wrclk,wrrst,wren,rdclk,rdrst,rden,input[datawidth-1:0]din,
    output[datawidth-1:0]dout, output full,empty
);

localparam ptrwidth = $clog2(depth);

wire[ptrwidth:0]g_wrptr_sync,g_rdptr_sync; //The 4-bit pointer isn't for addressing locations 0–15. Your memory has only 8 locations, addressed by the lower 3 bits. The extra MSB records wrap-around, which lets you tell full from empty.
wire[ptrwidth:0]bwrptr,brdptr;
wire[ptrwidth:0]gwrptr,grdptr;

wr_ptr_handler #(ptrwidth) wr_interface(wrclk,wrrst,wren, g_rdptr_sync, bwrptr,gwrptr,full);
rd_ptr_handler #(ptrwidth) rd_interface( rdclk,rdrst,rden,g_wrptr_sync,brdptr,grdptr, empty);

cdc2ff #(ptrwidth) synch_wrptr(rdclk,rdrst,gwrptr, g_wrptr_sync);
cdc2ff #(ptrwidth) synch_rdptr(wrclk,wrrst,grdptr,g_rdptr_sync);

fifo_memory#(depth,datawidth,ptrwidth)mem ( wrclk,wrrst,wren,rdclk,rdrst,rden,empty,full,din, bwrptr,brdptr,dout);

endmodule
