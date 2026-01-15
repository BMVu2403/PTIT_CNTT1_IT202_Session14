use social_network;

set @c = (
    select count(*)
    from information_schema.columns
    where table_schema = 'social_network'
      and table_name = 'posts'
      and column_name = 'comments_count'
);

set @sql = if(@c = 0,
    'alter table posts add column comments_count int default 0',
    'select 1'
);

prepare stmt from @sql;
execute stmt;
deallocate prepare stmt;

create table if not exists comments (
    comment_id int primary key auto_increment,
    post_id int not null,
    user_id int not null,
    content text not null,
    created_at datetime default current_timestamp,
    foreign key (post_id) references posts(post_id),
    foreign key (user_id) references users(user_id)
);

delimiter //

create procedure sp_post_comment(p_post_id int, p_user_id int, p_content text)
begin
    declare exit handler for sqlexception
    begin
        rollback;
    end;

    start transaction;

    insert into comments (post_id, user_id, content)
    values (p_post_id, p_user_id, p_content);

    savepoint after_insert;

    if p_content = 'error' then
        rollback to after_insert;
        commit;
    else
        update posts
        set comments_count = comments_count + 1
        where post_id = p_post_id;

        commit;
    end if;
end//

delimiter ;

call sp_post_comment(1, 1, 'binh luan thanh cong');

call sp_post_comment(1, 1, 'error');
