# --------------------------------------
# --------------------------------------
DROP PROCEDURE IF EXISTS ValidateQuery;
DELIMITER //
CREATE PROCEDURE ValidateQuery(IN qNum INT, IN queryTableName VARCHAR(255))
BEGIN
	DECLARE cname VARCHAR(64);
	DECLARE done INT DEFAULT FALSE;
	DECLARE cur CURSOR FOR SELECT c.column_name FROM information_schema.columns c WHERE 
c.table_schema='movies' AND c.table_name=queryTableName;
	DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;

	# Add the column fingerprints into a tmp table
	DROP TABLE IF EXISTS cFps;
	CREATE TABLE cFps (
  	  `val` VARCHAR(50) NOT NULL
	) 
	ENGINE = InnoDB;

	OPEN cur;
	read_loop: LOOP
		FETCH cur INTO cname;
		IF done THEN
      			LEAVE read_loop;
    		END IF;
		
		DROP TABLE IF EXISTS ordered_column;
		SET @order_by_c = CONCAT('CREATE TABLE ordered_column as SELECT ', cname, ' FROM ', queryTableName, ' ORDER BY ', cname);
		PREPARE order_by_c_stmt FROM @order_by_c;
		EXECUTE order_by_c_stmt;
		
		SET @query = CONCAT('SELECT md5(group_concat(', cname, ', "")) FROM ordered_column INTO @cfp');
		PREPARE stmt FROM @query;
		EXECUTE stmt;

		INSERT INTO cFps values(@cfp);
		DROP TABLE IF EXISTS ordered_column;
	END LOOP;
	CLOSE cur;

	# Order fingerprints
	DROP TABLE IF EXISTS oCFps;
	SET @order_by = 'CREATE TABLE oCFps as SELECT val FROM cFps ORDER BY val'; 
	PREPARE order_by_stmt FROM @order_by;
	EXECUTE order_by_stmt;

	# Read the values of the result
	SET @q_yours = 'SELECT md5(group_concat(val, "")) FROM oCFps INTO @yours';
	PREPARE q_yours_stmt FROM @q_yours;
	EXECUTE q_yours_stmt;

	SET @q_fp = CONCAT('SELECT fp FROM fingerprints WHERE qnum=', qNum,' INTO @rfp');
	PREPARE q_fp_stmt FROM @q_fp;
	EXECUTE q_fp_stmt;

	SET @q_diagnosis = CONCAT('select IF(@rfp = @yours, "OK", "ERROR") into @diagnosis');
	PREPARE q_diagnosis_stmt FROM @q_diagnosis;
	EXECUTE q_diagnosis_stmt;

	INSERT INTO results values(qNum, @rfp, @yours, @diagnosis);

	DROP TABLE IF EXISTS cFps;
	DROP TABLE IF EXISTS oCFps;
END//
DELIMITER ;

# --------------------------------------

# Execute queries (Insert here your queries).

# Validate the queries
drop table if exists results;
CREATE TABLE results (
  `qnum` INTEGER  NOT NULL,
  `rfp` VARCHAR(50)  NOT NULL,
  `yours` VARCHAR(50)  NOT NULL,
  `diagnosis` VARCHAR(10)  NOT NULL
)
ENGINE = InnoDB;


# -------------
# Q1
drop table if exists q;
create table q as # Do NOT delete this line. Add the query below.

SELECT m.title AS Title
FROM movie m, actor a, role r, movie_has_genre mg, genre g
WHERE m.movie_id = r.movie_id AND r.actor_id = a.actor_id AND m.movie_id = mg.movie_id AND mg.genre_id = g.genre_id AND a.last_name = 'Allen' AND g.genre_name = 'Comedy';

CALL ValidateQuery(1, 'q');
drop table if exists q;
# -------------


# -------------
# Q2
drop table if exists q;
create table q as # Do NOT delete this line. Add the query below.

SELECT d.last_name AS last_name, m.title AS title
FROM director d, movie_has_director md, movie m, actor a, role r
WHERE d.director_id = md.director_id AND md.movie_id = m.movie_id AND m.movie_id = r.movie_id AND r.actor_id = a.actor_id AND a.last_name = "Allen" AND d.director_id IN
	(SELECT d2.director_id
    FROM director d2, movie_has_director md2, movie m2, movie_has_genre mg2
    WHERE d2.director_id = md2.director_id AND md2.movie_id = m2.movie_id AND m2.movie_id = mg2.movie_id
	GROUP BY d2.director_id
	HAVING COUNT(DISTINCT mg2.genre_id) >= 2);

CALL ValidateQuery(2, 'q');
drop table if exists q;
# -------------


# -------------
# Q3
drop table if exists q;
create table q as # Do NOT delete this line. Add the query below.

SELECT a.last_name AS last_name    
FROM actor a  
WHERE EXISTS       
			(SELECT * FROM role r1, role r2, role r3, movie m1, movie m2, movie m3, director d1, director d2, director d3,
							movie_has_director mhd1, movie_has_director mhd2, movie_has_director mhd3,
                            movie_has_genre mhg1, movie_has_genre mhg2, movie_has_genre mhg3,
                            genre g1, genre g2, genre g3
				WHERE a.actor_id = r1.actor_id AND a.actor_id = r2.actor_id AND a.actor_id <> r3.actor_id
						AND m1.movie_id = r1.movie_id AND m2.movie_id = r2.movie_id AND m3.movie_id = r3.movie_id
						AND d1.director_id = mhd1.director_id AND d2.director_id = mhd2.director_id AND d3.director_id = mhd3.director_id 
                        AND m1.movie_id = mhd1.movie_id AND m2.movie_id = mhd2.movie_id AND m3.movie_id = mhd3.movie_id 
                        AND m2.movie_id = mhg2.movie_id AND m3.movie_id = mhg3.movie_id
                        AND g1.genre_id = mhg1.genre_id AND g2.genre_id = mhg2.genre_id AND g3.genre_id = mhg3.genre_id 
						AND a.last_name = d1.last_name AND a.last_name <> d2.last_name
						AND mhg2.genre_id = mhg3.genre_id AND mhd3.director_id = mhd1.director_id);    


CALL ValidateQuery(3, 'q');
drop table if exists q;
# -------------


# -------------
# Q4
drop table if exists q;
create table q as # Do NOT delete this line. Add the query below.

SELECT MAX(Yes_No) AS answer FROM 
	((SELECT 'yes' AS Yes_No
	FROM movie m, movie_has_genre mg, genre g
	WHERE m.movie_id = mg.movie_id AND mg.genre_id = g.genre_id AND g.genre_name = 'Drama' AND m.year = '1995'
	UNION ALL
	SELECT 'no' AS Yes_No
	FROM movie m, movie_has_genre mg, genre g
	WHERE m.movie_id = mg.movie_id AND mg.genre_id = g.genre_id AND (g.genre_name <> 'Drama' OR m.year <> '1995')) AS Yes_No);

CALL ValidateQuery(4, 'q');
drop table if exists q;
# -------------


# -------------
# Q5
drop table if exists q;
create table q as # Do NOT delete this line. Add the query below.

SELECT d1.last_name AS director_1, d2.last_name AS director_2
FROM director d1, director d2, movie m, movie_has_director mhd1, movie_has_director mhd2, 
	movie_has_genre mhg1, movie_has_genre mhg2, genre g
WHERE d1.director_id = mhd1.director_id AND d2.director_id = mhd2.director_id 
	AND m.movie_id = mhd1.movie_id AND m.movie_id = mhd2.movie_id
	AND m.year >= 2000 AND m.year < 2006 AND d1.last_name < d2.last_name
	AND m.movie_id = mhg1.movie_id AND m.movie_id = mhg2.movie_id
	AND g.genre_id = mhg1.genre_id AND g.genre_id = mhg2.genre_id
GROUP BY d1.last_name, d2.last_name
HAVING COUNT(mhg1.genre_id) >= 6;

CALL ValidateQuery(5, 'q');
drop table if exists q;
# -------------


# -------------
# Q6
drop table if exists q;
create table q as # Do NOT delete this line. Add the query below.

SELECT a.first_name AS actor_name, a.last_name AS actor_surname, COUNT(DISTINCT d.director_id) AS count
FROM actor a, role r, movie m, movie_has_director md, director d
WHERE a.actor_id = r.actor_id AND r.movie_id = m.movie_id AND m.movie_id = md.movie_id AND md.director_id = d.director_id
GROUP BY a.first_name, a.last_name
HAVING COUNT(DISTINCT m.movie_id) = 3;

CALL ValidateQuery(6, 'q');
drop table if exists q;
# -------------


# -------------
# Q7
drop table if exists q;
create table q as # Do NOT delete this line. Add the query below.

SELECT g.genre_id AS genre_id, COUNT(DISTINCT md.director_id) AS count
FROM genre g, movie_has_genre mg, movie m, movie_has_director md
WHERE g.genre_id = mg.genre_id AND mg.movie_id = m.movie_id AND m.movie_id = md.movie_id AND g.genre_id IN
	(SELECT g2.genre_id
    FROM genre g2, movie_has_genre mg2, movie m2
    WHERE g2.genre_id = mg2.genre_id AND mg2.movie_id = m2.movie_id AND m2.movie_id IN
		(SELECT m3.movie_id
		FROM movie m3, movie_has_genre mg3
        WHERE m3.movie_id = mg3.movie_id
        GROUP BY m3.movie_id
        HAVING COUNT(DISTINCT mg3.genre_id) = 1))
GROUP BY g.genre_id;

CALL ValidateQuery(7, 'q');
drop table if exists q;
# -------------


# -------------
# Q8
drop table if exists q;
create table q as # Do NOT delete this line. Add the query below.

SELECT a.actor_id
FROM actor a
WHERE NOT EXISTS
	(SELECT * FROM genre g
		WHERE NOT EXISTS
			(SELECT * FROM role r, movie_has_genre mhg, movie m
				WHERE g.genre_id = mhg.genre_id 
					AND m.movie_id = mhg.movie_id
					AND a.actor_id = r.actor_id AND m.movie_id = r.movie_id));

CALL ValidateQuery(8, 'q');
drop table if exists q;
# -------------


# -------------
# Q9
drop table if exists q;
create table q as # Do NOT delete this line. Add the query below.

SELECT g1.genre_id AS genre_id_1, g2.genre_id AS genre_id_2, COUNT(DISTINCT md1.director_id) AS count
FROM genre g1, genre g2, movie_has_genre mg1, movie_has_genre mg2, movie m1, movie m2, movie_has_director md1, movie_has_director md2
WHERE g1.genre_id = mg1.genre_id AND g2.genre_id = mg2.genre_id AND mg1.movie_id = m1.movie_id AND mg2.movie_id = m2.movie_id AND m1.movie_id = md1.movie_id AND m2.movie_id = md2.movie_id AND md1.director_id = md2.director_id AND g2.genre_id > g1.genre_id
GROUP BY g1.genre_id, g2.genre_id;

CALL ValidateQuery(9, 'q');
drop table if exists q;
# -------------


# -------------
# Q10
drop table if exists q;
create table q as # Do NOT delete this line. Add the query below.

SELECT g.genre_id AS genre, a.actor_id AS actor, COUNT(DISTINCT m.movie_id) AS count
FROM genre g, movie_has_genre mg, movie m, role r, actor a
WHERE g.genre_id = mg.genre_id AND mg.movie_id = m.movie_id AND m.movie_id = r.movie_id AND r.actor_id = a.actor_id AND m.movie_id IN
	(SELECT m2.movie_id AS movie2
    FROM movie m2, movie_has_director md2, director d2, movie_has_director md3, movie m3, movie_has_genre mg3, genre g3
    WHERE m2.movie_id = md2.movie_id AND md2.director_id = d2.director_id AND d2.director_id = md3.director_id AND md3.movie_id = m3.movie_id AND m3.movie_id = mg3.movie_id AND mg3.genre_id = g3.genre_id
    GROUP BY m2.movie_id
    HAVING COUNT(DISTINCT g3.genre_id) = 1)
GROUP BY g.genre_id, a.actor_id;

CALL ValidateQuery(10, 'q');
drop table if exists q;
# -------------

DROP PROCEDURE IF EXISTS RealValue;
DROP PROCEDURE IF EXISTS ValidateQuery;
DROP PROCEDURE IF EXISTS RunRealQueries;