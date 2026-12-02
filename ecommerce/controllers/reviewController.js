const reviewModel = require("../models/reviewModel");

// If it's our own error from the sql function (P0001), 
// show its message, else log it and send "Server error"
const handleError = (res, err) => {
  if (err.code === "P0001") {
    return res.status(400).json({ success: false, message: err.message });
  }
  console.error(err);
  res.status(500).json({ success: false, message: "Server error." });
};

const toIntOrNull = (v) => {
  const n = parseInt(v, 10);
  return Number.isNaN(n) ? null : n;
};

const createReview = async (req, res) => {
  try {
    const { productId, rating, reviewText } = req.body;
    const data = await reviewModel.createReview(req.user.id, toIntOrNull(productId), toIntOrNull(rating), reviewText);
    res.status(201).json({ success: true, message: "Review created.", reviewId: data.reviewId });
  } catch (err) {
    handleError(res, err);
  }
};

const updateReview = async (req, res) => {
  try {
    const { rating, reviewText } = req.body;
    await reviewModel.updateReview(req.user.id, toIntOrNull(req.params.id), toIntOrNull(rating), reviewText);
    res.json({ success: true, message: "Review updated." });
  } catch (err) {
    handleError(res, err);
  }
};

const deleteReview = async (req, res) => {
  try {
    await reviewModel.deleteReview(req.user.id, toIntOrNull(req.params.id));
    res.json({ success: true, message: "Review and its comments deleted." });
  } catch (err) {
    handleError(res, err);
  }
};

const getReviews = async (req, res) => {
  try {
    const reviews = await reviewModel.getReviews(req.user.id);
    res.json({ success: true, reviews });
  } catch (err) {
    handleError(res, err);
  }
};

module.exports = { createReview, updateReview, deleteReview, getReviews };