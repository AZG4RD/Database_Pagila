-- =============================================================
-- Task: Writing Queries With Multiple Solutions
-- Database: Sakila (PostgreSQL version)
-- =============================================================


-- =============================================================
-- Question 1: Which staff members made the highest revenue
--             for each store and deserve a bonus for 2017?
-- =============================================================

-- Solution 1: Using subquery with MAX
SELECT
    s.store_id,
    st.staff_id,
    st.first_name || ' ' || st.last_name  AS staff_name,
    SUM(p.amount)                          AS total_revenue
FROM payment p
JOIN staff st ON p.staff_id = st.staff_id
JOIN store s  ON st.store_id = s.store_id
WHERE EXTRACT(YEAR FROM p.payment_date) = 2022
GROUP BY s.store_id, st.staff_id, st.first_name, st.last_name
HAVING SUM(p.amount) = (
    SELECT MAX(sub.total)
    FROM (
        SELECT st2.store_id, SUM(p2.amount) AS total
        FROM payment p2
        JOIN staff st2 ON p2.staff_id = st2.staff_id
        WHERE EXTRACT(YEAR FROM p2.payment_date) = 2022
        GROUP BY st2.store_id, st2.staff_id
    ) sub
    WHERE sub.store_id = s.store_id
)
ORDER BY s.store_id;


-- Solution 2: Using RANK() window function
SELECT store_id, staff_id, staff_name, total_revenue
FROM (
    SELECT
        s.store_id,
        st.staff_id,
        st.first_name || ' ' || st.last_name             AS staff_name,
        SUM(p.amount)                                     AS total_revenue,
        RANK() OVER (
            PARTITION BY s.store_id
            ORDER BY SUM(p.amount) DESC
        )                                                 AS rnk
    FROM payment p
    JOIN staff st ON p.staff_id = st.staff_id
    JOIN store s  ON st.store_id = s.store_id
    WHERE EXTRACT(YEAR FROM p.payment_date) = 2022
    GROUP BY s.store_id, st.staff_id, st.first_name, st.last_name
) ranked
WHERE rnk = 1
ORDER BY store_id;


-- =============================================================
-- Question 2: Which five movies were rented more than the others,
--             and what is the expected age of the audience?
-- =============================================================

-- Solution 1: Simple GROUP BY + ORDER BY + LIMIT
SELECT
    f.title,
    f.rating,
    COUNT(r.rental_id) AS rental_count
FROM rental r
JOIN inventory i  ON r.inventory_id = i.inventory_id
JOIN film f       ON i.film_id = f.film_id
GROUP BY f.film_id, f.title, f.rating
ORDER BY rental_count DESC
LIMIT 5;


-- Solution 2: Using DENSE_RANK() window function
SELECT title, rating, rental_count
FROM (
    SELECT
        f.title,
        f.rating,
        COUNT(r.rental_id)                                    AS rental_count,
        DENSE_RANK() OVER (ORDER BY COUNT(r.rental_id) DESC)  AS dr
    FROM rental r
    JOIN inventory i ON r.inventory_id = i.inventory_id
    JOIN film f      ON i.film_id = f.film_id
    GROUP BY f.film_id, f.title, f.rating
) ranked
WHERE dr <= 5
ORDER BY rental_count DESC;


-- =============================================================
-- Question 3: Which actors/actresses didn't act for a longer
--             period of time than the others?
-- =============================================================

-- Solution 1: Actors with earliest last appearance (longest inactivity)
SELECT
    a.actor_id,
    a.first_name || ' ' || a.last_name     AS actor_name,
    MAX(f.release_year)                    AS last_active_year,
    (SELECT MAX(f2.release_year) FROM film f2)::int
        - MAX(f.release_year)::int         AS inactive_years
FROM actor a
JOIN film_actor fa ON a.actor_id = fa.actor_id
JOIN film f        ON fa.film_id = f.film_id
GROUP BY a.actor_id, a.first_name, a.last_name
ORDER BY last_active_year ASC
LIMIT 10;


-- Solution 2: Using RANK() window function
SELECT actor_name, last_active_year, inactive_years
FROM (
    SELECT
        a.first_name || ' ' || a.last_name                        AS actor_name,
        MAX(f.release_year)::int                                   AS last_active_year,
        (SELECT MAX(f2.release_year) FROM film f2)::int
            - MAX(f.release_year)::int                             AS inactive_years,
        RANK() OVER (ORDER BY MAX(f.release_year) ASC)             AS rnk
    FROM actor a
    JOIN film_actor fa ON a.actor_id = fa.actor_id
    JOIN film f        ON fa.film_id = f.film_id
    GROUP BY a.actor_id, a.first_name, a.last_name
) ranked
WHERE rnk <= 10
ORDER BY inactive_years DESC;
