package com.example.demo.api;

import com.fasterxml.jackson.annotation.JsonProperty;

public class HelloWorldResponse {

    private String message;

    public HelloWorldResponse() {
        // Jackson deserialization
    }

    public HelloWorldResponse(String message) {
        this.message = message;
    }

    @JsonProperty
    public String getMessage() {
        return message;
    }
}