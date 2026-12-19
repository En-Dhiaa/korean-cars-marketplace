namespace KoreaAuto.Domain.Enums;

public enum UserRole
{
    Customer = 0,
    Staff = 1,
    Admin = 2
}

public enum CarRequestStatus
{
    New = 0,
    InReview = 1,
    Contacted = 2,
    Quoted = 3,
    Completed = 4,
    Cancelled = 5
}

public enum MessageType
{
    Text = 0,
    Image = 1,
    System = 2
}

public enum CarProviderType
{
    EncarApi = 0,
    EncarData = 1
}
