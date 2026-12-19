-- CREATING THE TABLE AND LOADING THE DATA FROM CSV
CREATE TABLE customers (
    customer_id INT,
    age INT,
    gender VARCHAR(10),
    item_purchased VARCHAR(50),
    category VARCHAR(30),
    purchase_amount DECIMAL(10,2),
    location VARCHAR(50),
    size VARCHAR(5),
    color VARCHAR(30),
    season VARCHAR(20),
    review_rating DECIMAL(3,1),
    subscription_status VARCHAR(5),
    shipping_type VARCHAR(30),
    discount_applied VARCHAR(5),
    previous_purchases INT,
    payment_method VARCHAR(30),
    frequency_of_purchases VARCHAR(30),
    frequency_score INT,
    promo_dependency_score INT,
    value_score DECIMAL(10,4),
    value_tier VARCHAR(10),
    loyalty_score DECIMAL(10,4),
    loyalty_score_2 DECIMAL(10,4),
	loyalty_tier VARCHAR (10),
    satisfaction_flag INT
);

SELECT * FROM customers;


-- ======================================================================================
-- Adding age_group column
-- Five brackets chosen to cover the full age range

ALTER TABLE customers
    ADD COLUMN age_group VARCHAR(20);

UPDATE customers
SET age_group =
    CASE
        WHEN age BETWEEN 18 AND 25 THEN 'Young Adults'
        WHEN age BETWEEN 26 AND 35 THEN 'Early Career'
        WHEN age BETWEEN 36 AND 45 THEN 'Mid Career'
        WHEN age BETWEEN 46 AND 55 THEN 'Established'
        ELSE                             'Senior'
    END;


-- ============================================================================================

--   What separates high-value customers from low-value ones?

WITH loyalty_metrics AS (
    SELECT
        loyalty_tier,
        purchase_amount,
        previous_purchases,
        value_score,
        promo_dependency_score
    FROM customers
)
SELECT
    loyalty_tier,
    COUNT(*)                                    AS customer_count,
    ROUND(AVG(purchase_amount),        2)       AS avg_purchase_amount,
    ROUND(AVG(previous_purchases),     2)       AS avg_previous_purchases,
    ROUND(AVG(value_score),            2)       AS avg_value_score,
    ROUND(AVG(promo_dependency_score), 2)       AS avg_promo_dependency
FROM loyalty_metrics
GROUP BY loyalty_tier
ORDER BY avg_previous_purchases DESC;

-- INSIGHTS:
-- Purchase amount is nearly identical across tiers (~$59.80)
-- Previous purchases drops sharply: High(36) > Mid(25) > Low(13)
-- Promo dependency rises sharply: High(0.15) < Mid(0.43) < Low(0.77)

-- ==================================================================================

--   Does subscription status predict customer value?
--   Are High value customers more likely to be subscribed?

WITH subscription_data AS (
    SELECT
        value_tier,
        subscription_status,
        customer_id
    FROM customers
)
SELECT
    value_tier,
    COUNT(*)                                                         AS total_customers,
    COUNT(CASE WHEN subscription_status = 'Yes' THEN 1 END)          AS subscribed_count,
    ROUND(
        COUNT(CASE WHEN subscription_status = 'Yes' THEN 1 END)
        * 100.0 / COUNT(*),2)                                        AS subscription_rate_pct
FROM subscription_data
GROUP BY value_tier
ORDER BY value_tier;

-- INSIGHTS:
-- Subscription rate is ~27% across ALL value tiers.
-- A High value customer is no more likely to be subscribed.
-- Subscription does not predict value.
-- This validates Phase 1 decision to exclude subscription from loyalty_score_2.

-- =========================================================================================

--   Which category + gender combinations show the strongest repeat purchase behavior?

WITH category_gender_metrics AS (
    SELECT
        category,
        gender,
        previous_purchases,
        loyalty_score_2,
        customer_id
    FROM customers
)
SELECT
    category,
    gender,
    COUNT(*)                                AS customer_count,
    ROUND(AVG(previous_purchases), 2)       AS avg_previous_purchases,
    ROUND(AVG(loyalty_score_2),    2)       AS avg_loyalty_score
FROM category_gender_metrics
GROUP BY
    category,
    gender
ORDER BY avg_previous_purchases DESC;

-- INSIGHTS:
-- Male customers show slightly higher previous purchases across all categories 
-- Males have lower loyalty scores than females.


-- ======================================================================================

--   Why do male customers have more previous purchases but
--   lower loyalty scores than female customers?
--
-- Hypothesis:
--   Male customers are more promo dependent, which suppresses
--   their loyalty_score_2 despite higher raw purchase counts, whereas,
--   female customers buy organically without incentives.


WITH gender_promo AS (
    SELECT
        gender,
        promo_dependency_score
    FROM customers
)
SELECT
    gender,
    COUNT(*)                                        AS customer_count,
    ROUND(AVG(promo_dependency_score), 4)           AS avg_promo_dependency,
    SUM(promo_dependency_score)                     AS promo_dependent_customers,
    COUNT(*) - SUM(promo_dependency_score)          AS organic_customers
FROM gender_promo
GROUP BY gender
ORDER BY avg_promo_dependency DESC;

-- INSIGHTS:
-- Female: 0.00 promo dependency - EVERY female customer is organic
-- Male:   0.63 promo dependency - 63% of male customers use discounts
-- Hypothesis CONFIRMED.
-- Every discount applied to a female customer is pure margin waste.


-- =========================================================================================

--   Which seasons are associated with lower-tenure customers
--   vs those with high previous purchase counts?
--   Are certain seasons acquisition seasons vs retention seasons?


WITH season_metrics AS (
    SELECT
        season,
        previous_purchases,
        loyalty_score_2,
        promo_dependency_score,
        customer_id
    FROM customers
)
SELECT
    season,
    COUNT(*)                                    AS customer_count,
    ROUND(AVG(previous_purchases),     2)       AS avg_previous_purchases,
    ROUND(AVG(loyalty_score_2),        2)       AS avg_loyalty_score,
    ROUND(AVG(promo_dependency_score), 2)       AS avg_promo_dependency
FROM season_metrics
GROUP BY season
ORDER BY avg_previous_purchases DESC;

-- INSIGHTS:
-- Seasonal variation in tenure is minimal 

-- =============================================================================================

--   Which category-season combinations attract the high tenure customers vs newer ones?
--   Which combinations are entry points vs retention drivers?


WITH category_season_metrics AS (
    SELECT
        category,
        season,
        previous_purchases,
        loyalty_score_2,
        promo_dependency_score,
        customer_id
    FROM customers
)
SELECT
    category,
    season,
    COUNT(*)                                    AS customer_count,
    ROUND(AVG(previous_purchases),     2)       AS avg_previous_purchases,
    ROUND(AVG(loyalty_score_2),        2)       AS avg_loyalty_score,
    ROUND(AVG(promo_dependency_score), 2)       AS avg_promo_dependency
FROM category_season_metrics
GROUP BY
    category,
    season
ORDER BY avg_previous_purchases DESC;

-- INSIGHTS:
-- Previous purchases is flat across all combinations (24-27)
-- Clothing + Fall: one of the largest organic segment (427 customers, 0.36 promo dependency)
-- Footwear + Fall: most discount dependent (0.49) and lowest tenure — weakest segment.


-- ==================================================================================================

--   Which states signal organic demand vs discount driven
--   volume? Where does the brand have genuine brand pull?


WITH state_metrics AS (
    SELECT
        location,
        purchase_amount,
        previous_purchases,
        loyalty_score_2,
        promo_dependency_score,
        customer_id
    FROM customers
)
SELECT
    location,
    COUNT(*)                                 AS customer_count,
    ROUND(AVG(purchase_amount),        2)    AS avg_purchase_amount,
    ROUND(AVG(previous_purchases),     2)    AS avg_previous_purchases,
    ROUND(AVG(loyalty_score_2),        2)    AS avg_loyalty_score,
    ROUND(AVG(promo_dependency_score), 2)    AS avg_promo_dependency
FROM state_metrics
GROUP BY location
ORDER BY avg_promo_dependency ASC;

-- INSIGHTS:
-- National average promo dependency: 0.43
-- States below 0.43 represent markets with genuine brand pull.


-- ===================================================================

--   Which states combine low promo dependency WITH meaningful
--   customer volume (an indicator for untapped markets)?


WITH state_metrics AS (
    SELECT
        location,
        purchase_amount,
        previous_purchases,
        loyalty_score_2,
        promo_dependency_score,
        customer_id
    FROM customers
)
SELECT
    location,
    COUNT(*)							 	AS customer_count,
    ROUND(AVG(purchase_amount),        2)   AS avg_purchase_amount,
    ROUND(AVG(previous_purchases),     2)	AS avg_previous_purchases,
    ROUND(AVG(loyalty_score_2),        2)   AS avg_loyalty_score,
    ROUND(AVG(promo_dependency_score), 2)   AS avg_promo_dependency
FROM state_metrics
GROUP BY location
HAVING
    ROUND(AVG(promo_dependency_score), 2) < 0.43
    AND COUNT(*) > 60
ORDER BY avg_purchase_amount DESC;

-- INSIGHTS:
-- Alaska ($67.60, 0.40) and Arizona ($66.55, 0.34) are top targets.
-- Montana (96 customers, 0.38) is largest organic base.
-- These states have genuine brand pull and not discount driven volume.




-- ============================================================

--   Within organically strong states, what do customers buy?
--   Does category preference differ in organic vs discount markets?


WITH organic_states AS (
    SELECT location
    FROM customers
    GROUP BY location
    HAVING
        AVG(promo_dependency_score) < 0.43
        AND COUNT(*) > 60
),
organic_customers AS (
    SELECT
        c.location,
        c.category,
        c.purchase_amount,
        c.previous_purchases,
        c.promo_dependency_score,
        c.customer_id
    FROM customers c
    INNER JOIN organic_states os
        ON c.location = os.location
)
SELECT
    location,
    category,
    COUNT(*)                                    AS customer_count,
    ROUND(AVG(purchase_amount),        2)       AS avg_purchase_amount,
    ROUND(AVG(previous_purchases),     2)       AS avg_previous_purchases,
    ROUND(AVG(promo_dependency_score), 2)       AS avg_promo_dependency
FROM organic_customers
GROUP BY
    location,
    category
ORDER BY
    location        ASC,
    customer_count  DESC;

-- INSIGHTS:
-- Clothing dominates every organic state by volume, hence, primary entry point.
-- Accessories shows lowest promo dependency in organic states (0.24-0.30).
-- Footwear shows elevated promo dependency even in organic states.
-- Alaska Clothing: highest spend ($67.55) with moderate dependency (0.42).



-- =========================================================================================

--   Which age demographics are organically valuable but commercially underlevered?

WITH age_segmented AS (
    SELECT
        customer_id,
        purchase_amount,
        previous_purchases,
        loyalty_score_2,
        promo_dependency_score,
        age_group
    FROM customers
)
SELECT
    age_group,
    COUNT(*)                                    AS customer_count,
    ROUND(AVG(purchase_amount),        2)       AS avg_purchase_amount,
    ROUND(AVG(previous_purchases),     2)       AS avg_previous_purchases,
    ROUND(AVG(loyalty_score_2),        2)       AS avg_loyalty_score,
    ROUND(AVG(promo_dependency_score), 2)       AS avg_promo_dependency
FROM age_segmented
GROUP BY age_group
ORDER BY avg_loyalty_score DESC;

-- INSIGHTS:
-- Senior (56+): largest segment (1,105); biggest volume opportunity.
-- Young Adults (18-25): smallest and newest, but competitive spend ($60.65).
-- Age shows minimal variation overall




-- ==================================================================================

--   Do customers who pay differently show different loyalty and
--   value profiles? What payment method do the brand's best customers prefer?


WITH payment_metrics AS (
    SELECT
        payment_method,
        purchase_amount,
        previous_purchases,
        loyalty_score_2,
        promo_dependency_score,
        customer_id
    FROM customers
)
SELECT
    payment_method,
    COUNT(*)                                    AS customer_count,
    ROUND(AVG(purchase_amount),        2)       AS avg_purchase_amount,
    ROUND(AVG(previous_purchases),     2)       AS avg_previous_purchases,
    ROUND(AVG(loyalty_score_2),        2)       AS avg_loyalty_score,
    ROUND(AVG(promo_dependency_score), 2)       AS avg_promo_dependency
FROM payment_metrics
GROUP BY payment_method
ORDER BY avg_loyalty_score DESC;

-- INSIGHTS:
-- Payment method shows minimal variation overall, hence, not a
-- reliable predictor of customer value. Brand should not
-- make targeting decisions based on payment preference alone.




-- =======================================================================

--   Are satisfied customers more loyal and less promo dependent?
--   Does satisfaction correlate with customer value?


WITH satisfaction_segments AS (
    SELECT
        satisfaction_flag,
        purchase_amount,
        previous_purchases,
        loyalty_score_2,
        promo_dependency_score,
        value_score,
        customer_id
    FROM customers
)
SELECT
    CASE
        WHEN satisfaction_flag = 1 THEN 'Satisfied (Rating >= 4.0)'
        ELSE                            'Not Satisfied (Rating < 4.0)'
    END                                             AS satisfaction_group,
    COUNT(*)                                        AS customer_count,
    ROUND(AVG(purchase_amount),        2)           AS avg_purchase_amount,
    ROUND(AVG(previous_purchases),     2)           AS avg_previous_purchases,
    ROUND(AVG(loyalty_score_2),        2)           AS avg_loyalty_score,
    ROUND(AVG(promo_dependency_score), 2)           AS avg_promo_dependency,
    ROUND(AVG(value_score),            2)           AS avg_value_score
FROM satisfaction_segments
GROUP BY satisfaction_flag
ORDER BY satisfaction_flag DESC;

-- INSIGHTS:
-- Satisfied and unsatisfied customers show similar profiles.
-- 58% of customers (2,266) are unsatisfied.
-- Brand may be retaining dissatisfied customers through discounts
-- rather than genuine satisfaction.




-- ========================================================================

--   Which specific segments are prime candidates for promotional sunset?
--   Who is loyal enough to keep buying without discount incentives?


WITH segment_metrics AS (
    SELECT
        loyalty_tier,
        gender,
        age_group,
        purchase_amount,
        previous_purchases,
        loyalty_score_2,
        promo_dependency_score,
        value_score,
        customer_id
    FROM customers
)
SELECT
    loyalty_tier,
    gender,
    age_group,
    COUNT(*)                                    AS customer_count,
    ROUND(AVG(purchase_amount),        2)       AS avg_purchase_amount,
    ROUND(AVG(previous_purchases),     2)       AS avg_previous_purchases,
    ROUND(AVG(loyalty_score_2),        2)       AS avg_loyalty_score,
    ROUND(AVG(promo_dependency_score), 2)       AS avg_promo_dependency,
    ROUND(AVG(value_score),            2)       AS avg_value_score
FROM segment_metrics
GROUP BY
    loyalty_tier,
    gender,
    age_group
ORDER BY
    avg_loyalty_score   DESC,
    avg_promo_dependency DESC;

-- INSIGHTS:
-- All female customers show 0.00 promo dependency across ALL tiers.
-- 		Every discount applied to them is pure margin waste.
-- High loyalty males: 0.28-0.31 promo dependency despite 0.76+ loyalty.
--   These are the prime gradual sunset candidates.
-- Low loyalty males: 0.86-0.91 promo dependency.
--   Removing discounts here risks immediate churn.




-- ============================================================

--   What does the brand's ideal customer look like
--   demographically? Who will still be buying in 2 years?

WITH ideal_customers AS (
    SELECT
        gender,
        age_group,
        purchase_amount,
        previous_purchases,
        value_score,
        customer_id
    FROM customers
    WHERE
        loyalty_tier            = 'High'
        AND promo_dependency_score  = 0
        AND satisfaction_flag       = 1
)
SELECT
    gender,
    age_group,
    COUNT(*)                                AS customer_count,
    ROUND(AVG(purchase_amount),  2)         AS avg_purchase_amount,
    ROUND(AVG(previous_purchases), 2)       AS avg_previous_purchases,
    ROUND(AVG(value_score),      2)         AS avg_value_score
FROM ideal_customers
GROUP BY
    gender,
    age_group
ORDER BY customer_count DESC;

-- INSIGHTS:
-- Female Early Career (26-35): largest ideal group (47 customers, $64.21 avg spend)
-- Male Established (46-55): highest spend ($71.13) among ideal customers



-- ==================================================================

--   What do ideal customers buy and how do they pay?
--   Which category + payment combinations dominate?

WITH ideal_customers AS (
    SELECT
        category,
        payment_method,
        purchase_amount,
        previous_purchases,
        value_score,
        customer_id
    FROM customers
    WHERE
        loyalty_tier            = 'High'
        AND promo_dependency_score  = 0
        AND satisfaction_flag       = 1
)
SELECT
    category,
    payment_method,
    COUNT(*)                                AS customer_count,
    ROUND(AVG(purchase_amount),  2)         AS avg_purchase_amount,
    ROUND(AVG(previous_purchases), 2)       AS avg_previous_purchases,
    ROUND(AVG(value_score),      2)         AS avg_value_score
FROM ideal_customers
GROUP BY
    category,
    payment_method
ORDER BY customer_count DESC;

-- INSIGHTS:
-- Clothing + Cash: largest segment (34 customers, $66.65 avg spend)
-- Footwear + Bank Transfer: highest spend ($76.63) and value (0.79)
-- Accessories + Venmo: highest previous purchases (46.45) but low spend




-- ============================================================

--   Where are the brand's ideal customers concentrated?
--   Which states should be priority expansion targets?

WITH ideal_customers AS (
    SELECT
        location,
        purchase_amount,
        previous_purchases,
        value_score,
        customer_id
    FROM customers
    WHERE
        loyalty_tier            = 'High'
        AND promo_dependency_score  = 0
        AND satisfaction_flag       = 1
)
SELECT
    location,
    COUNT(*)                                AS customer_count,
    ROUND(AVG(purchase_amount),  2)         AS avg_purchase_amount,
    ROUND(AVG(previous_purchases), 2)       AS avg_previous_purchases,
    ROUND(AVG(value_score),      2)         AS avg_value_score
FROM ideal_customers
GROUP BY location
ORDER BY customer_count DESC
LIMIT 10;

-- INSIGHTS:
-- Alabama (14), Georgia (13) are largest ideal customer states.
-- Nevada: highest spend ($77.64) and previous purchases (41.73).



-- ============================================================

--   If the brand stopped discounting female customers,
--   and loyal male customers, how much margin could be recovered?


WITH female_revenue AS (
    SELECT
        gender,
        promo_dependency_score,
        COUNT(*)                            AS customer_count,
        ROUND(AVG(purchase_amount), 2)      AS avg_purchase,
        ROUND(SUM(purchase_amount), 2)      AS total_revenue
    FROM customers
    WHERE gender = 'Female'
    GROUP BY
        gender,
        promo_dependency_score
),
male_revenue AS (
    SELECT
        gender,
        promo_dependency_score,
        COUNT(*)                            AS customer_count,
        ROUND(AVG(purchase_amount), 2)      AS avg_purchase,
        ROUND(SUM(purchase_amount), 2)      AS total_revenue
    FROM customers
    WHERE gender = 'Male'
    GROUP BY
        gender,
        promo_dependency_score
)
SELECT * FROM female_revenue
UNION ALL
SELECT * FROM male_revenue
ORDER BY
    gender                  ASC,
    promo_dependency_score  ASC;

-- ANALYSIS:
-- Female customers ($75,191 revenue, 0% promo dependency):
--   No margin currently lost. Action: ensure females are NEVER
--   added to discount campaigns — protects full margin going forward.
--
-- High loyalty males (~$25,140 revenue, 28% promo dependency):
--   Genuine recoverable margin = $25,140 x 28% x 15% = $1,056/cycle
--   These customers buy organically 72% of the time already.
--   Gradual sunset recovers this without risking revenue.
--
-- TOTAL GENUINELY RECOVERABLE: ~$1,056 per transaction cycle
-- Annualized (fortnightly buyers): ~$13,728