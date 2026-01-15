use social_network;

alter table posts
add column likes_count int default 0;

create table if not exists likes (
    like_id int primary key auto_increment,
    post_id int not null,
    user_id int not null,
    unique key unique_like (post_id, user_id),
    foreign key (post_id) references posts(post_id),
    foreign key (user_id) references users(user_id)
);

delimiter //

create procedure add_like_transaction(p_post_id int, p_user_id int)
begin
    declare exit handler for sqlexception
    begin
        rollback;
    end;

    start transaction;

    insert into likes (post_id, user_id)
    values (p_post_id, p_user_id);

    update posts
    set likes_count = likes_count + 1
    where post_id = p_post_id;

    commit;
end//

delimiter ;

call add_like_transaction(1, 1);

call add_like_transaction(1, 1);
