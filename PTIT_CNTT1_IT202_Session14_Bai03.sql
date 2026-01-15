use social_network;

set @c1 = (
    select count(*)
    from information_schema.columns
    where table_schema = 'social_network'
      and table_name = 'users'
      and column_name = 'following_count'
);

set @c2 = (
    select count(*)
    from information_schema.columns
    where table_schema = 'social_network'
      and table_name = 'users'
      and column_name = 'followers_count'
);

set @sql1 = if(@c1 = 0,
    'alter table users add column following_count int default 0',
    'select 1'
);

set @sql2 = if(@c2 = 0,
    'alter table users add column followers_count int default 0',
    'select 1'
);

prepare stmt1 from @sql1;
execute stmt1;
deallocate prepare stmt1;

prepare stmt2 from @sql2;
execute stmt2;
deallocate prepare stmt2;

create table if not exists followers (
    follower_id int not null,
    followed_id int not null,
    primary key (follower_id, followed_id),
    foreign key (follower_id) references users(user_id),
    foreign key (followed_id) references users(user_id)
);

create table if not exists follow_log (
    log_id int primary key auto_increment,
    follower_id int,
    followed_id int,
    created_at datetime default current_timestamp
);

delimiter //

create procedure sp_follow_user(p_follower_id int, p_followed_id int)
begin
    declare v_count int;

    declare exit handler for sqlexception
    begin
        rollback;
    end;

    start transaction;

    select count(*) into v_count
    from users
    where user_id in (p_follower_id, p_followed_id);

    if v_count < 2 then
        insert into follow_log (follower_id, followed_id)
        values (p_follower_id, p_followed_id);
        rollback;
    elseif p_follower_id = p_followed_id then
        insert into follow_log (follower_id, followed_id)
        values (p_follower_id, p_followed_id);
        rollback;
    else
        select count(*) into v_count
        from followers
        where follower_id = p_follower_id
          and followed_id = p_followed_id;

        if v_count > 0 then
            insert into follow_log (follower_id, followed_id)
            values (p_follower_id, p_followed_id);
            rollback;
        else
            insert into followers (follower_id, followed_id)
            values (p_follower_id, p_followed_id);

            update users
            set following_count = following_count + 1
            where user_id = p_follower_id;

            update users
            set followers_count = followers_count + 1
            where user_id = p_followed_id;

            commit;
        end if;
    end if;
end//

delimiter ;

call sp_follow_user(1, 2);

call sp_follow_user(1, 2);

call sp_follow_user(1, 1);

call sp_follow_user(1, 999);
