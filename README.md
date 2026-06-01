# ChatService

A distributed messaging demo application built using **.NET 10.0** and **.NET Aspire**. It demonstrates a decoupled publisher-consumer architecture using **RabbitMQ** to send and process chat messages asynchronously.

---

## 🎯 Main Agenda

The primary goal of this repository is to demonstrate how to implement and orchestrate a decoupled, asynchronous messaging flow between a Web API and a background worker. Using **.NET Aspire**, the orchestration of infrastructure (like RabbitMQ) is defined directly in C# code, enabling seamless local development and container integration.

### Core Architecture Flow
1. **Web API (`ChatService`)** exposes an HTTP POST endpoint (`/api/messages`).
2. The user sends a chat message.
3. The API publishes the message payload to a RabbitMQ queue (`chat-messages`).
4. **Background Worker (`ChatService.Worker`)** subscribes to the same RabbitMQ queue, consumes the message, and processes it asynchronously.

---

## 🛠️ Project Structure

The solution consists of the following components:

- **[ChatService.AppHost](file:///Users/nithincharles/Documents/Dev/Projects/ChatService/ChatService.AppHost)**: The .NET Aspire orchestrator project. It configures the RabbitMQ container resource (`messaging`) with a management plugin and binds it to the publisher and worker projects.
- **[ChatService](file:///Users/nithincharles/Documents/Dev/Projects/ChatService/ChatService)**: An ASP.NET Core Web API project that acts as the messaging producer. It features a [MessagesController](file:///Users/nithincharles/Documents/Dev/Projects/ChatService/ChatService/Controllers/MessagesController.cs) that handles incoming messages. It also integrates **Scalar** for interactive API documentation.
- **[ChatService.Worker](file:///Users/nithincharles/Documents/Dev/Projects/ChatService/ChatService.Worker)**: A background worker service that acts as the consumer. It uses the `RabbitMQ.Client` to asynchronously listen to the queue and output messages to the logger.
- **[ChatService.ServiceDefaults](file:///Users/nithincharles/Documents/Dev/Projects/ChatService/ChatService.ServiceDefaults)**: A shared project that sets up default resilience, health checks, metrics, and tracing for .NET Aspire services.

---

## 🚀 Running the Application

### Prerequisites
- **.NET 10 SDK** or later
- **Docker Desktop** (or a compatible container runtime) to host the RabbitMQ container

### Steps to Run
1. Navigate to the root directory of the repository.
2. Run the .NET Aspire Host:
   ```bash
   dotnet run --project ChatService.AppHost/ChatService.AppHost.csproj
   ```
3. Open the **.NET Aspire Dashboard** using the URL printed in the console. From the dashboard, you can monitor the status, logs, traces, and metrics of your services, as well as access the RabbitMQ Management UI and the API.

---

## 📖 API Documentation & Testing

Once the application is running:
- You can access the **Scalar API Reference** UI via the Web API endpoint (typically shown in the Aspire Dashboard).
- **Post a Chat Message**:
  - **Endpoint**: `POST /api/Messages`
  - **Request Body**:
    ```json
    {
      "content": "Hello, asynchronous messaging!",
      "sender": "User123"
    }
    ```
  - **Response**:
    ```json
    {
      "status": "Success",
      "message": "Message sent to RabbitMQ",
      "sentData": {
        "content": "Hello, asynchronous messaging!",
        "sender": "User123"
      }
    }
    ```
- You will see the background worker pick up and log the message in real time.
