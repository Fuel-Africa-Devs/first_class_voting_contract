// voting contract.. 
// fn vote
//  view result
//  create vote 
//  create a voting id

contract;
use std::{block::timestamp, storage::storage_vec::*, string::String, vec::Vec};
use std::{bytes::Bytes, bytes_conversions::{b256::*, u16::*, u256::*, u32::*, u64::*}};
use std::array_conversions::{b256::*, u16::*, u256::*, u32::*, u64::*};
struct VoteInfo {
    unique_id: u256,
    username: b256,
    count: u64,
}

storage {
    votes_id: u256 = 0, // 
    votes_infos: StorageMap<u256, StorageVec<VoteInfo>> = StorageMap {},
    votes_timeout: StorageMap<u256, u256> = StorageMap {}, // vote id to timeout
}

abi VotingContract {
    #[storage(read, write)]
    fn create_vote(vote_ends: u256) -> u256; // inec create ballot
    #[storage(read, write)]
    fn create_contestant(id: u256, username: b256) -> u256;
    #[storage(read, write)]
    fn vote(vote_id: u256, voter_unique_id: u256) -> b256;
    #[storage(read)]
    fn view_winner(id: u256) -> b256;
}

impl VotingContract for Contract {
    #[storage(read, write)]
    fn create_vote(vote_ends: u256) -> u256 {
        let current_time = timestamp(); //
        require(
            vote_ends <= current_time
                .as_u256(),
            "Vote end time must be in the future",
        );
        let current_vote_id = storage.votes_id.read(); // 0 
        storage.votes_timeout.insert(current_vote_id, vote_ends); // vote id to timeout
        storage.votes_id.write(storage.votes_id.read() + 1);
        storage.votes_id.read()
    }

    #[storage(read, write)]
    fn create_contestant(id: u256, username: b256) -> u256 {
        require(storage.votes_id.read() >= id, "Invalid vote ID");
        require(
            storage
                .votes_timeout
                .get(id)
                .read() > timestamp()
                .as_u256(),
            "Voting period has ended",
        );
        let mut votes = storage.votes_infos.get(id);
        let unique_id = votes.len().as_u256();
        let new_vote_info: VoteInfo = VoteInfo {
            unique_id,
            username: username,
            count: 0,
        };
        votes.push(new_vote_info);
        storage.votes_infos.insert(id, votes.read());
        unique_id
    }
    #[storage(read, write)]
    fn vote(vote_id: u256, voter_unique_id: u256) -> b256 {
        let mut votes = storage.votes_infos.get(vote_id);
        require(
            votes
                .len()
                .as_u256() > voter_unique_id,
            "Invalid contestant ID",
        );
        require(
            storage
                .votes_timeout
                .get(vote_id)
                .read() > timestamp()
                .as_u256(),
            "Voting period has ended",
        );

        let mut username_result = b256::from_le_bytes(Bytes::new());
        let mut i = 0;
        while i < votes.len() {
            if votes.get(i).unwrap().read().unique_id == voter_unique_id {
                let modifed_vote_info = VoteInfo {
                    unique_id: voter_unique_id,
                    username: votes.get(i).unwrap().read().username,
                    count: votes.get(i).unwrap().read().count + 1,
                };

                votes.set(i, modifed_vote_info);
                username_result = votes.get(i).unwrap().read().username; // clone to return
                // username_result = from_str_array(votes.get(i).unwrap().read().username); // clone to return
                break;
            }
        }
        let _ = storage.votes_infos.try_insert(vote_id, votes.read());
        username_result
    }
    #[storage(read)]
    fn view_winner(id: u256) -> b256 {
        let votes = storage.votes_infos.get(id);
        require(votes.len() > 0, "No contestants found for this vote ID");
        let mut winner: VoteInfo = votes.get(0).unwrap().read();
        let mut i = 0;

        while i < votes.len() {
            let current_vote_info = votes.get(i).unwrap().read();
            if current_vote_info.count > winner.count {
                winner = current_vote_info;
            }
        }
        winner.username
    }
}
