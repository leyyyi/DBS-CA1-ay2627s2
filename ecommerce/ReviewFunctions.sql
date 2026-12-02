CREATE OR REPLACE FUNCTION public.create_review(
    p_member_id INTEGER, p_product_id INTEGER, p_rating INTEGER, p_review_text TEXT
) RETURNS INTEGER
LANGUAGE plpgsql AS $$
DECLARE
    v_review_id INTEGER;
BEGIN
    IF p_member_id IS NULL OR NOT EXISTS (SELECT 1 FROM public.member m WHERE m.id = p_member_id) THEN
        RAISE EXCEPTION 'Member not found.';
    END IF;
    IF p_product_id IS NULL OR NOT EXISTS (SELECT 1 FROM public.product p WHERE p.id = p_product_id) THEN
        RAISE EXCEPTION 'Product not found.';
    END IF;
    IF p_rating IS NULL OR p_rating < 1 OR p_rating > 5 THEN
        RAISE EXCEPTION 'Rating must be a whole number between 1 and 5.';
    END IF;
    IF p_review_text IS NULL OR LENGTH(TRIM(p_review_text)) = 0 THEN
        RAISE EXCEPTION 'Review text cannot be empty.';
    END IF;
    IF LENGTH(p_review_text) > 1000 THEN
        RAISE EXCEPTION 'Review text cannot exceed 1000 characters.';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM public.sale_order so
        JOIN public.sale_order_item soi ON soi.sale_order_id = so.id
        WHERE so.member_id = p_member_id AND soi.product_id = p_product_id
    ) THEN
        RAISE EXCEPTION 'You can only review products that you have ordered.';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM public.sale_order so
        JOIN public.sale_order_item soi ON soi.sale_order_id = so.id
        WHERE so.member_id = p_member_id AND soi.product_id = p_product_id
          AND so.status = 'COMPLETED'
    ) THEN
        RAISE EXCEPTION 'You can only review a product after your order is COMPLETED.';
    END IF;

    IF EXISTS (SELECT 1 FROM public.review r
               WHERE r.member_id = p_member_id AND r.product_id = p_product_id) THEN
        RAISE EXCEPTION 'You have already reviewed this product. Please update your existing review.';
    END IF;

    INSERT INTO public.review (member_id, product_id, rating, review_text)
    VALUES (p_member_id, p_product_id, p_rating, TRIM(p_review_text))
    RETURNING id INTO v_review_id;

    RETURN v_review_id;
END;
$$;


CREATE OR REPLACE FUNCTION public.update_review(
    p_member_id INTEGER, p_review_id INTEGER, p_rating INTEGER, p_review_text TEXT
) RETURNS VOID
LANGUAGE plpgsql AS $$
DECLARE
    v_owner INTEGER;
BEGIN
    IF p_rating IS NULL OR p_rating < 1 OR p_rating > 5 THEN
        RAISE EXCEPTION 'Rating must be a whole number between 1 and 5.';
    END IF;
    IF p_review_text IS NULL OR LENGTH(TRIM(p_review_text)) = 0 THEN
        RAISE EXCEPTION 'Review text cannot be empty.';
    END IF;
    IF LENGTH(p_review_text) > 1000 THEN
        RAISE EXCEPTION 'Review text cannot exceed 1000 characters.';
    END IF;

    SELECT r.member_id INTO v_owner FROM public.review r WHERE r.id = p_review_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Review not found.';
    END IF;
    IF v_owner IS DISTINCT FROM p_member_id THEN
        RAISE EXCEPTION 'You can only update your own reviews.';
    END IF;

    UPDATE public.review
    SET rating = p_rating, review_text = TRIM(p_review_text), updated_at = NOW()
    WHERE id = p_review_id;
END;
$$;


CREATE OR REPLACE FUNCTION public.delete_review(
    p_member_id INTEGER, p_review_id INTEGER
) RETURNS VOID
LANGUAGE plpgsql AS $$
DECLARE
    v_owner INTEGER;
BEGIN
    SELECT r.member_id INTO v_owner FROM public.review r WHERE r.id = p_review_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Review not found.';
    END IF;
    IF v_owner IS DISTINCT FROM p_member_id THEN
        RAISE EXCEPTION 'You can only delete your own reviews.';
    END IF;

    DELETE FROM public.comment c WHERE c.review_id = p_review_id;
    DELETE FROM public.review r WHERE r.id = p_review_id;
END;
$$;


CREATE OR REPLACE FUNCTION public.get_reviews(p_member_id INTEGER)
RETURNS TABLE (
    review_id INTEGER, product_id INTEGER, product_name VARCHAR, rating SMALLINT,
    review_text TEXT, created_at TIMESTAMP, updated_at TIMESTAMP, comment_count BIGINT
)
LANGUAGE plpgsql AS $$
BEGIN
    IF p_member_id IS NULL OR NOT EXISTS (SELECT 1 FROM public.member m WHERE m.id = p_member_id) THEN
        RAISE EXCEPTION 'Member not found.';
    END IF;

    RETURN QUERY
    SELECT r.id, r.product_id, p.name, r.rating, r.review_text, r.created_at, r.updated_at,
           (SELECT COUNT(*) FROM public.comment c WHERE c.review_id = r.id)
    FROM public.review r
    JOIN public.product p ON p.id = r.product_id
    WHERE r.member_id = p_member_id
    ORDER BY r.updated_at DESC;
END;
$$;