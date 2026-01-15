drop database if exists social_network;
create database social_network;
use social_network;

create table users (
    user_id int primary key auto_increment,
    username varchar(50) not null,
    posts_count int default 0
);

create table posts (
    post_id int primary key auto_increment,
    user_id int not null,
    content text not null,
    created_at datetime default current_timestamp,
    foreign key (user_id) references users(user_id)
);

insert into users (username) values ('alice'), ('bob');

delimiter //

create procedure add_post_transaction(p_user_id int, p_content text)
begin
    declare exit handler for sqlexception
    begin
        rollback;
    end;

    start transaction;

    insert into posts (user_id, content)
    values (p_user_id, p_content);

    update users
    set posts_count = posts_count + 1
    where user_id = p_user_id;

    commit;
end//

delimiter ;

call add_post_transaction(1, 'bai viet thanh cong');

call add_post_transaction(999, 'bai viet loi');
