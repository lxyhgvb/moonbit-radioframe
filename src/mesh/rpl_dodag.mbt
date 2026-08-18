///|
pub(all) struct DodagNode {
  node_id : UInt
  mut rank : Int
  mut parent_id : UInt?
} derive(Eq, Debug)

///|
pub fn DodagNode::root(node_id : UInt) -> DodagNode {
  { node_id, rank: 256, parent_id: None } // Root rank = MinHopRankIncrease (256)
}

///|
pub fn DodagNode::non_root(node_id : UInt) -> DodagNode {
  { node_id, rank: 65535, parent_id: None } // Infinite rank
}

///|
pub fn calculate_mrhof_rank(
  parent_rank : Int,
  link_etx : Int, // Expected Transmission Count * 128
) -> Int {
  let new_rank = parent_rank + link_etx
  if new_rank > 65535 {
    65535
  } else {
    new_rank
  }
}

///|
pub fn DodagNode::update_parent(
  self : DodagNode,
  parent_id : UInt,
  parent_rank : Int,
  link_etx : Int,
) -> Bool {
  let candidate_rank = calculate_mrhof_rank(parent_rank, link_etx)
  // Hysteresis threshold: only switch if candidate rank is lower by at least 128
  if candidate_rank + 128 < self.rank {
    self.rank = candidate_rank
    self.parent_id = Some(parent_id)
    true
  } else {
    false
  }
}
