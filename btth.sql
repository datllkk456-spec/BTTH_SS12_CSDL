-- TẠO DATABASE
CREATE DATABASE SocialNetworkDB;
USE SocialNetworkDB;
 
-- BẢNG USERS
CREATE TABLE users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- BẢNG POSTS
CREATE TABLE posts (
    post_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    content TEXT NOT NULL,
    is_deleted BOOLEAN DEFAULT FALSE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_posts_users
    FOREIGN KEY (user_id)
    REFERENCES users(user_id)
    ON DELETE CASCADE
);

-- INDEX TỐI ƯU NEWSFEED
CREATE INDEX idx_posts_created_at
ON posts(created_at);

-- BẢNG COMMENTS
CREATE TABLE comments (
    comment_id INT PRIMARY KEY AUTO_INCREMENT,
    post_id INT NOT NULL,
    user_id INT NOT NULL,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_comments_posts
    FOREIGN KEY (post_id)
    REFERENCES posts(post_id)
    ON DELETE CASCADE,

    CONSTRAINT fk_comments_users
    FOREIGN KEY (user_id)
    REFERENCES users(user_id)
    ON DELETE CASCADE
);

-- BẢNG FRIENDS
CREATE TABLE friends (
    user_id INT,
    friend_id INT,
    status VARCHAR(20),

    PRIMARY KEY (user_id, friend_id),

    CONSTRAINT chk_friend_status
    CHECK (status IN ('pending', 'accepted')),

    CONSTRAINT chk_not_self_friend
    CHECK (user_id <> friend_id),

    CONSTRAINT fk_friends_user
    FOREIGN KEY (user_id)
    REFERENCES users(user_id)
    ON DELETE CASCADE,

    CONSTRAINT fk_friends_friend
    FOREIGN KEY (friend_id)
    REFERENCES users(user_id)
    ON DELETE CASCADE
);

-- BẢNG LIKES
CREATE TABLE likes (
    user_id INT,
    post_id INT,

    PRIMARY KEY (user_id, post_id),

    CONSTRAINT fk_likes_users
    FOREIGN KEY (user_id)
    REFERENCES users(user_id)
    ON DELETE CASCADE,

    CONSTRAINT fk_likes_posts
    FOREIGN KEY (post_id)
    REFERENCES posts(post_id)
    ON DELETE CASCADE
);

-- VIEW 1: HIỂN THỊ THÔNG TIN USER AN TOÀN
-- Không chứa password
CREATE VIEW view_user_info AS
SELECT
    user_id,
    username,
    email,
    created_at
FROM users;

-- VIEW 2: THỐNG KÊ TƯƠNG TÁC BÀI VIẾT
-- LEFT JOIN để bài chưa có tương tác vẫn hiện
-- Chỉ lấy bài chưa bị xóa mềm
CREATE VIEW view_post_statistics AS
SELECT
    p.post_id,
    p.content,
    u.username,

    COUNT(DISTINCT l.user_id) AS total_likes,

    COUNT(DISTINCT c.comment_id) AS total_comments

FROM posts p

LEFT JOIN users u
ON p.user_id = u.user_id

LEFT JOIN likes l
ON p.post_id = l.post_id

LEFT JOIN comments c
ON p.post_id = c.post_id

WHERE p.is_deleted = FALSE

GROUP BY
    p.post_id,
    p.content,
    u.username;

-- PROCEDURE 1: ĐĂNG KÝ USER
-- Kiểm tra email tồn tại
DELIMITER //

CREATE PROCEDURE sp_add_user(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100)
)
BEGIN

    DECLARE email_count INT;

    SELECT COUNT(*)
    INTO email_count
    FROM users
    WHERE email = p_email;

    IF email_count > 0 THEN

        SELECT 'Email da duoc su dung' AS message;

    ELSE

        INSERT INTO users(username, password, email)
        VALUES(p_username, p_password, p_email);

        SELECT 'Dang ky thanh cong' AS message;

    END IF;

END //

DELIMITER ;

-- PROCEDURE 2: ĐĂNG BÀI VIẾT
-- Trả về post_id vừa tạo
DELIMITER //

CREATE PROCEDURE sp_create_post(
    IN p_user_id INT,
    IN p_content TEXT,
    OUT p_new_post_id INT
)
BEGIN

    INSERT INTO posts(user_id, content)
    VALUES(p_user_id, p_content);

    SET p_new_post_id = LAST_INSERT_ID();

END //

DELIMITER ;

-- PROCEDURE 3: LẤY DANH SÁCH BẠN BÈ PHÂN TRANG
DELIMITER //

CREATE PROCEDURE sp_get_friends(
    IN p_user_id INT,
    IN p_limit INT,
    IN p_offset INT
)
BEGIN

    SELECT
        u.user_id,
        u.username,
        u.email

    FROM friends f

    JOIN users u
    ON f.friend_id = u.user_id

    WHERE f.user_id = p_user_id
    AND f.status = 'accepted'

    LIMIT p_limit OFFSET p_offset;

END //

DELIMITER ;

-- MOCK DATA USERS
INSERT INTO users(username, password, email)
VALUES
('an', '123456', 'an@gmail.com'),
('binh', '123456', 'binh@gmail.com'),
('cuong', '123456', 'cuong@gmail.com');

-- MOCK DATA POSTS
INSERT INTO posts(user_id, content)
VALUES
(1, 'Hello moi nguoi'),
(2, 'Hom nay troi dep'),
(3, 'Dang hoc MySQL');

-- MOCK DATA COMMENTS
INSERT INTO comments(post_id, user_id, content)
VALUES
(1, 2, 'Bai viet hay'),
(1, 3, 'Toi dong y'),
(2, 1, 'Chinh xac');

-- MOCK DATA LIKES
INSERT INTO likes(user_id, post_id)
VALUES
(1, 2),
(2, 1),
(3, 1);

-- MOCK DATA FRIENDS
INSERT INTO friends(user_id, friend_id, status)
VALUES
(1, 2, 'accepted'),
(1, 3, 'accepted'),
(2, 3, 'pending');

-- TEST VIEW USER INFO
SELECT * FROM view_user_info;

-- TEST VIEW POST STATISTICS
SELECT * FROM view_post_statistics;

-- TEST PROCEDURE ADD USER
CALL sp_add_user(
    'david',
    '123456',
    'david@gmail.com'
);

-- TEST PROCEDURE CREATE POST
SET @new_post_id = 0;

CALL sp_create_post(
    1,
    'Bai viet moi',
    @new_post_id
);

SELECT @new_post_id AS new_post_id;

-- TEST PROCEDURE GET FRIENDS
CALL sp_get_friends(
    1,
    10,
    0
);