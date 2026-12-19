
CREATE PROCEDURE [dbo].[InsertVisitStatus]
(
	@statusId bigint,
	@statusName nvarchar(100),
	@statusNameEN varchar(100),
	@isActive bit
)
AS
	SET NOCOUNT OFF;
INSERT INTO [visitStatus] ([statusId], [statusName], [statusNameEN], [isActive]) VALUES (@statusId, @statusName, @statusNameEN, @isActive);
	
SELECT statusId, statusName, statusNameEN, isActive FROM visitStatus WHERE (statusId = @statusId)

GO

