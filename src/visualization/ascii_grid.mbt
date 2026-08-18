///|
pub fn render_ascii_topology_grid(
  graph : @topology.NetworkGraph,
  width? : Int = 40,
  height? : Int = 10,
) -> String {
  let grid = Array::make(height, Array::make(width, '.'))

  // Find max bounding box
  let mut max_x = 1.0
  let mut max_y = 1.0
  for i = 0; i < graph.nodes.length(); i = i + 1 {
    let pos = graph.nodes[i].position
    if pos.x > max_x {
      max_x = pos.x
    }
    if pos.y > max_y {
      max_y = pos.y
    }
  }

  for i = 0; i < graph.nodes.length(); i = i + 1 {
    let node = graph.nodes[i]
    let gx = (node.position.x / max_x * (width - 1).to_double()).to_int()
    let gy = (node.position.y / max_y * (height - 1).to_double()).to_int()
    let clamp_x = if gx < 0 { 0 } else if gx >= width { width - 1 } else { gx }
    let clamp_y = if gy < 0 {
      0
    } else if gy >= height {
      height - 1
    } else {
      gy
    }

    let char_id = (node.node_id % 10U).reinterpret_as_int() + 0x30
    grid[clamp_y][clamp_x] = match char_id {
      0x30 => '0'
      0x31 => '1'
      0x32 => '2'
      0x33 => '3'
      0x34 => '4'
      0x35 => '5'
      0x36 => '6'
      0x37 => '7'
      0x38 => '8'
      0x39 => '9'
      _ => 'N'
    }
  }

  let buf = StringBuilder::new()
  buf.write_string("=== Wireless Topology ASCII Grid ===\n")
  for y = 0; y < height; y = y + 1 {
    for x = 0; x < width; x = x + 1 {
      buf.write_char(grid[y][x])
    }
    buf.write_char('\n')
  }
  buf.to_string()
}
