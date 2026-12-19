






CREATE PROCEDURE [dbo].[BE_Employee_Update]
(
	@supervisorId bigint,
	@employeeName nvarchar(255),
	@idNo nvarchar(255),
	@userId nvarchar(128),
	@address nvarchar(255),
	@mobileNo1 nvarchar(255),
	@mobileNo2 nvarchar(255),
	@company nvarchar(255),
	@jobTitle nvarchar(255),
	@qualification nvarchar(255),
	@hiringDate date,
	@isActive bit,
	@remarks nvarchar(255),
	@Original_employeeId bigint,
	@employeeId bigint
)
AS
	SET NOCOUNT OFF;
UPDATE [employees] SET [supervisorId] = @supervisorId, [employeeName] = @employeeName, [idNo] = @idNo, [userSecId] = @userId, [address] = @address, [mobileNo1] = @mobileNo1, [mobileNo2] = @mobileNo2, [company] = @company, [jobTitle] = @jobTitle, [qualification] = @qualification, [hiringDate] = @hiringDate, [isActive] = @isActive, [remarks] = @remarks WHERE (([employeeId] = @Original_employeeId));
	
SELECT employeeId, ISNULL(supervisorId,'')'supervisorId', employeeName, idNo, userSecId, address, mobileNo1, mobileNo2, company, jobTitle, qualification, hiringDate, isActive, remarks FROM employees WHERE (employeeId = @employeeId)

GO

