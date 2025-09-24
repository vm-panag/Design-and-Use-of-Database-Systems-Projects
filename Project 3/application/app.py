# ----- CONFIGURE YOUR EDITOR TO USE 4 SPACES PER TAB ----- #
import pymysql as db
import settings
import sys

def connection():
    ''' User this function to create your connections '''
    con = db.connect(
        settings.mysql_host, 
        settings.mysql_user, 
        settings.mysql_passwd, 
        settings.mysql_schema)
    
    return con

def updateRank(rank1, rank2, movieTitle):

    # Create a new connection
    con=connection()
    
    # Create a cursor on the connection
    cur=con.cursor()

    try:
        float(rank1)
    except ValueError:
        return [("status",),("error",),]
    try:
        float(rank2)
    except ValueError:
        return [("status",),("error",),]

    if float(rank1) < 0 or float(rank1) > 10 or float(rank2) < 0 or float(rank2) > 10:
        return [("status",),("error",),]

    sql = ("""SELECT CASE
                  WHEN EXISTS (SELECT m.title FROM movie m WHERE m.title = %s GROUP BY m.title HAVING COUNT(*) = 1)
                      THEN 'ok'
                  ELSE 'error'
              END 
              AS status;""")

    cur.execute(sql, (movieTitle,))
    result = cur.fetchone()

    if (result[0] == 'error'):
        return [("status",),("error",),]

    sql = ("""UPDATE movie SET `rank` = CASE
                  WHEN `rank` IS NOT NULL
                      THEN (`rank` + %s + %s) / 3
                  ELSE (%s + %s) / 2
              END
              WHERE title = %s;""")

    cur.execute(sql, (rank1, rank2, rank1, rank2, movieTitle))
    con.commit()

    print (rank1, rank2, movieTitle)
    
    return [("status",),("ok",),]


def colleaguesOfColleagues(actorId1, actorId2):

    # Create a new connection
    con=connection()
    
    # Create a cursor on the connection
    cur=con.cursor()

    sql = ("""SELECT DISTINCT m.title, c.actor_id AS c, d.actor_id AS d, a.actor_id AS a, b.actor_id AS b
              FROM movie m, movie m1, movie m2, actor a, actor b, actor c, actor d, role ra, role rb, role rc, role rc1, role rd, role rd1
              WHERE m.movie_id = rc.movie_id AND m.movie_id = rd.movie_id AND c.actor_id = rc.actor_id AND d.actor_id = rd.actor_id 
                  AND m1.movie_id = rc1.movie_id AND m1.movie_id = ra.movie_id AND c.actor_id = rc1.actor_id AND a.actor_id = ra.actor_id
                  AND m2.movie_id = rd1.movie_id AND m2.movie_id = rb.movie_id AND d.actor_id = rd1.actor_id AND b.actor_id = rb.actor_id
                  AND c.actor_id <> d.actor_id AND c.actor_id <> a.actor_id AND c.actor_id <> b.actor_id
                  AND d.actor_id <> a.actor_id AND d.actor_id <> b.actor_id AND a.actor_id <> b.actor_id
                  AND a.actor_id = %s AND b.actor_id = %s;""")  

    cur.execute(sql, (actorId1, actorId2))
    result = cur.fetchall()

    print (actorId1, actorId2)
    
    return [("movieTitle", "colleagueOfActor1", "colleagueOfActor2", "actor1","actor2",),] + list(result)

def actorPairs(actorId):

    # Create a new connection
    con=connection()
    
    # Create a cursor on the connection
    cur=con.cursor()

    sql = """SELECT actors.actor_id AS actors
             FROM actor actors
             WHERE NOT EXISTS
                 (SELECT * FROM actor a, role r, role r1, movie m, movie m1, movie_has_genre mhg, movie_has_genre mhg1, genre g, genre g1
                 WHERE actors.actor_id = r1.actor_id AND m1.movie_id = r1.movie_id AND m1.movie_id = mhg1.movie_id AND mhg1.genre_id = g1.genre_id 
                     AND a.actor_id = r.actor_id AND m.movie_id = r.movie_id AND m.movie_id = mhg.movie_id AND mhg.genre_id = g.genre_id
                     AND a.actor_id = %s AND g1.genre_id = g.genre_id)
             AND NOT EXISTS  
                 (SELECT * FROM actor a2, role r2, role r3, movie m2, movie m3, movie_has_genre mhg2, movie_has_genre mhg3, genre g2, genre g3
                 WHERE actors.actor_id = r3.actor_id AND m3.movie_id = r3.movie_id AND m3.movie_id = mhg3.movie_id AND mhg3.genre_id = g3.genre_id 
                     AND a2.actor_id = r2.actor_id AND m2.movie_id = r2.movie_id AND m2.movie_id = mhg2.movie_id AND mhg2.genre_id = g2.genre_id
                     AND a2.actor_id = %s 
                 GROUP BY actors.actor_id
                 HAVING COUNT(DISTINCT g2.genre_id) + COUNT(DISTINCT g3.genre_id) < 7);"""

    cur.execute(sql, (actorId, actorId))
    result = cur.fetchall()

    #sql = """SELECT a2.actor_id
    #         FROM actor a, role r, movie m, movie_has_genre mg, genre g, actor a2, role r2, movie m2, movie_has_genre mg2, genre g2
    #         WHERE a.actor_id = r.actor_id AND r.movie_id = m.movie_id AND m.movie_id = mg.movie_id AND mg.genre_id = g.genre_id AND a.actor_id = %s AND a2.actor_id = r2.actor_id AND r2.movie_id = m2.movie_id AND m2.movie_id = mg2.movie_id AND mg2.genre_id = g2.genre_id AND a2.actor_id <> a.actor_id
    #         GROUP BY a2.actor_id, a.actor_id
    #         HAVING SUM(CASE WHEN g2.genre_id = g.genre_id THEN 1 ELSE 0 END) = 0 AND COUNT(DISTINCT g2.genre_id) + COUNT(DISTINCT g.genre_id) >= 7;"""

    #cur.execute(sql, (actorId,))
    #result = cur.fetchall()

    print (actorId)
    
    return [("actor2Id",),] + list(result)

def selectTopNactors(n):

    # Create a new connection
    con=connection()
    
    # Create a cursor on the connection
    cur=con.cursor()

    cur.execute("SET @genre_rank := NULL, @current_genre := NULL;")
    
    sql = """SELECT derived_table.genre AS genre, derived_table.actor AS actor, derived_table.count AS count
             FROM (
                 SELECT derived_table2.genre AS genre, derived_table2.actor AS actor, derived_table2.count AS count, @genre_rank := IF(@current_genre = derived_table2.genre, @genre_rank + 1, 1) AS genre_rank, @current_genre := derived_table2.genre AS current_genre
                 FROM (
                     SELECT g.genre_name AS genre, a.actor_id AS actor, COUNT(*) AS count
                     FROM genre g, movie_has_genre mg, movie m, role r, actor a
                     WHERE g.genre_id = mg.genre_id AND mg.movie_id = m.movie_id AND m.movie_id = r.movie_id AND r.actor_id = a.actor_id
                     GROUP BY g.genre_name, a.actor_id
                     ORDER BY g.genre_name, count DESC) AS derived_table2) AS derived_table
             WHERE genre_rank <= %s;"""

    cur.execute(sql, (n,))
    result = cur.fetchall()

    print(n)

    return [("genreName", "actorId", "numberOfMovies"),] + list(result)

