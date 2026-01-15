use social_network;

set @c = (
    select count(*)
    from information_schema.columns
    where table_schema = 'social_network'
      and table_name = 'users'
      and column_name = 'friends_count'
);

set @sql = if(@c = 0,
    'alter table users add column friends_count int default 0',
    'select 1'
);

prepare stmt from @sql;
execute stmt;
deallocate prepare stmt;

create table if not exists friend_requests (
    request_id int primary key auto_increment,
    from_user_id int not null,
    to_user_id int not null,
    status enum('pending','accepted','rejected') default 'pending',
    foreign key (from_user_id) references users(user_id),
    foreign key (to_user_id) references users(user_id)
);

create table if not exists friends (
    user_id int not null,
    friend_id int not null,
    primary key (user_id, friend_id),
    foreign key (user_id) references users(user_id),
    foreign key (friend_id) references users(user_id)
);

delimiter //

create procedure sp_accept_friend_request(p_request_id int, p_to_user_id int)
begin
    declare v_from_user int;
    declare v_count int;

    declare exit handler for sqlexception
    begin
        rollback;
    end;

    set transaction isolation level repeatable read;
    start transaction;

    select from_user_id
    into v_from_user
    from friend_requests
    where request_id = p_request_id
      and to_user_id = p_to_user_id
      and status = 'pending';

    if v_from_user is null then
        rollback;
    else
        select count(*) into v_count
        from friends
        where user_id = v_from_user
          and friend_id = p_to_user_id;

        if v_count > 0 then
            rollback;
        else
            insert into friends (user_id, friend_id)
            values (v_from_user, p_to_user_id),
                   (p_to_user_id, v_from_user);

            update users
            set friends_count = friends_count + 1
            where user_id in (v_from_user, p_to_user_id);

            update friend_requests
            set status = 'accepted'
            where request_id = p_request_id;

            commit;
        end if;
    end if;
end//

delimiter ;

insert into friend_requests (from_user_id, to_user_id)
values (1, 2);

call sp_accept_friend_request(1, 2);

call sp_accept_friend_request(1, 2);
