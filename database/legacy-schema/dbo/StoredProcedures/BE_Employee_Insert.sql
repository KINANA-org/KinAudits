






CREATE PROCEDURE [dbo].[BE_Employee_Insert]
(
	@supervisorId bigint,
	@employeeName nvarchar(255),
	@userId nvarchar(128),
	@address nvarchar(255),
	@mobileNo1 nvarchar(255),
	@mobileNo2 nvarchar(255),
	@company nvarchar(255),
	@jobTitle nvarchar(255),
	@qualification nvarchar(255),
	@hiringDate date,
	@isActive bit,
	@remarks nvarchar(255)
)
AS
	SET NOCOUNT OFF;
INSERT INTO [employees] ([supervisorId], [employeeName], [userSecId], [address], [mobileNo1], [mobileNo2], [company], [jobTitle], [qualification], [hiringDate], [isActive], [remarks]) VALUES (@supervisorId, @employeeName, @userId, @address, @mobileNo1, @mobileNo2, @company, @jobTitle, @qualification, @hiringDate, @isActive, @remarks);

GO

