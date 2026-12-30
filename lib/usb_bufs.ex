defmodule EHLS.USBHost.Bufs do
  @moduledoc """
  The packet buffers between the CPU and the transaction engine in elixir-hls, with the
  ports of the hand-written `usb_bufs.v` it replaces (at the tag v0.2.0).

  Two memories of 512 bytes shared with the CPU (the package's `tx_buf` and `rx_buf`): TX, which the CPU writes in
  32-bit words and the engine reads a byte at a time, and RX, which the engine writes a byte at a time and the
  CPU reads in words. The engine's side is on the ULPI clock, in a domain without a reset (the memories
  keep what they hold, as the hand-written ones): the byte of TX at `buf_tx_raddr` comes out one clock later; RX takes
  `rx_wbyte` at `rx_waddr` at the clock `cpu_rx_we` is 1.
  """
  use EHLS, blocks: [EHLS.USBHost]

  # the CPU's transaction's offset (cpu_off) added to an address: where its OUT data starts in TX and where
  # its IN data goes in RX, modulo 512 (bulk IN's bytes go to its own banks, not to RX)
  @spec at_offset({u9, u9}) :: u9
  def at_offset({addr, off}), do: (addr + off) &&& 0x1FF

  definstance bufs, on: :fpga do
    clock_domain(:ulpi_mem, clock: :ulpi_clk)
    off = input(:cpu_off, clock: :ulpi_mem)

    read_at = {input(:buf_tx_raddr, clock: :ulpi_mem), off} |> at_offset()
    read(:tx_buf, read_at) |> output(:buf_tx_rbyte)

    write_at = {input(:rx_waddr, clock: :ulpi_mem), off} |> at_offset()
    write(:rx_buf, write_at, input(:rx_wbyte, clock: :ulpi_mem), when: input(:cpu_rx_we, clock: :ulpi_mem))
  end
end
