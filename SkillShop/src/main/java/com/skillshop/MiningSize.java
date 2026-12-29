package com.skillshop;

public enum MiningSize {
    FULL("Full size"),
    SMALL("3x3"),
    SINGLE("Precision (1 block)");

    public static final MiningSize[] ALL = values();

    public final String title;

    MiningSize(String title) {
        this.title = title;
    }
}
